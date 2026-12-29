"""Camisa de manga corta: abierta con musculosa (neutro) o con la piel (flaco), prendida, o tirante de panza.  python3 ropa_camisa.py [cuerpos...] [--foto archivo]"""
import ropa_torso as R
from ropa_torso import *

MED = (CB - 1) // 2                         # la columna del medio de la delantera: ahí se corta en dos
BOTONES = (9, 20, 31, 42, 53, 64)           # filas con botón
# lugares en el atlas (px): x, y, ancho, alto
C_CUELLO, C_TAPETA, C_BOLSILLO, C_BOTON, C_INTERIOR, C_PUNO = (8, 640, 1000, 64), (8, 716, 640, 30), (8, 760, 140, 160), (700, 731, 13), (180, 760, 230, 256), (430, 760, 400, 40)


class PrendaAbierta(Prenda):
    """La delantera son dos paños («frenteA», del lado Izq, y «frenteB»); «frente» los da juntos, como si fuera uno."""
    def id(s, nombre, f=slice(None), c=slice(None)):
        if nombre != "frente": return Prenda.id(s, nombre, f, c)
        return np.concatenate([Prenda.id(s, "frenteA"), Prenda.id(s, "frenteB")[:, 1:]], 1)[f, c]


def camisa(n, pasos=2600):
    t = CAMISA[n]; m = Maniqui(n); M, info = moldes_torso(m, t, **CORTES["camisa"]); T = info["T"]; f = M["frente"]; abierta = t["cierre"] in ("musculosa", "piel"); dentro = None
    if t["cierre"] == "musculosa":
        dentro = remera(n, T=MUSCULOSA, corte_=CORTES["musculosa"], mangas=False)
        x = dentro.x; d = T(x); tope = .006 + .03 * suave(.12, .05, np.abs(x[:, 0])) * suave(1.42, 1.25, x[:, 1]); x = x - T.grad(x) * np.clip(d - tope, 0, .06)[:, None]; dentro.x = alisar(dentro.vecinos(), x, 2)   # la de adentro va pegada donde la tapa la camisa
    mangas = [molde_manga(m, t, info, M, l) for l in ("Der", "Izq")]; pa = [f.plano[:, :MED + 1].copy(), f.plano[:, MED:].copy()]; ia = [f.inicio[:, :MED + 1].copy(), f.inicio[:, MED:].copy()]
    if abierta:                              # se saca una tira del medio y se separa: cada lado cuelga solo
        y = np.linspace(0, 1, FB)[:, None]
        for q, i, s_ in ((pa[0], ia[0], -1), (pa[1], ia[1], 1)):
            k = np.clip(1 - np.abs(q[..., 0]) / info["medio"], 0, 1) ** 1.5; ab = t["abre"] * (.35 + .65 * suave(0, .35, y)); q[..., 0] += s_ * k * ab; i[..., 0] += s_ * k * ab * 1.25
    p = PrendaAbierta([Molde("frenteA", pa[0], ia[0]), Molde("frenteB", pa[1], ia[1]), M["espalda"]] + mangas); nc = 9
    for c in (slice(0, nc), slice(-nc, None)): p.coser(p.id("frente", 0, c), p.id("espalda", 0, c))
    for c in (0, -1): p.coser(p.id("frente", slice(AB - 1, None), c), p.id("espalda", slice(AB - 1, None), c))
    for l, c in (("Der", -1), ("Izq", 0)):
        q = "manga" + l; p.coser(p.id(q, 0), np.concatenate([p.id("frente", slice(AB - 1, None, -1), c), p.id("espalda", slice(1, AB), c)])); p.coser(p.id(q, slice(None), 0), p.id(q, slice(None), -1))
    fi = {"prendida": np.arange(8, 72), "tirante": np.array([b + d for b in BOTONES for d in (-1, 0, 1)])}.get(t["cierre"])
    if fi is not None: p.coser(p.id("frenteA", fi, -1), p.id("frenteB", fi, 0))
    p.armar(rigidez={"frenteA": 1.6, "frenteB": 1.6}); N = p.N; esm = np.zeros(p.n, bool); esm[p.desde["mangaDer"]:] = 1
    usa = np.stack([~esm, np.ones(p.n, bool), esm], 1); U = np.zeros((N, 3), bool); np.logical_or.at(U, p.w, usa); mar = np.tile([-.004, .005, .006], (p.n, 1)); alta = np.zeros(p.n, bool)
    for q in ("frente", "espalda"): alta[p.id(q, slice(0, AB - 6)).ravel()] = 1
    mar[alta, 0] = .005; mar[:, 0] += .011 * (dentro is not None) * ~esm; mar[:, 1] += .009 * (dentro is not None) * ~esm; MM = np.full((N, 3), -1.); np.maximum.at(MM, p.w, mar); fij = np.full((N, 3), 1e9); fu = np.zeros(N); h = p.w[np.r_[p.id("frente", 0, slice(0, nc)), p.id("frente", 0, slice(-nc, None))]]; fij[h] = p.x0[h]; fij[h, 1] = 1e9; fu[h] = .05
    if abierta: h = np.unique(p.w[np.r_[p.id("frenteA", slice(0, 3)).ravel(), p.id("frenteB", slice(0, 3)).ravel()]]); h = h[fu[h] == 0]; fij[h] = p.x0[h] + T.grad(p.x0[h]) * np.clip(mar[0, 1] + .004 - T(p.x0[h]), 0, .03)[:, None]; fu[h] = .03   # el escote abierto no se desploma
    p.simular([m.brazos, T, m.brazos], MM, U, (fij, fu), pasos=pasos, dt=1 / 900., g=3.2, freno=.994, roce=.45); p.info, p.m_, p.dentro = info, m, dentro; acomodar(p, m, T); return p


def cuello_camisa(t, p):
    """Cuello camisero: pie y hoja doblada para afuera, con las puntas adelante."""
    a, b = NC - 1, CB - NC; w = p.w[np.concatenate([p.id("frenteA", 0, slice(MED, a, -1)), p.id("espalda", 0, slice(a, b + 1)), Prenda.id(p, "frenteB", 0, slice(b - MED - 1, None, -1))])]; w = w[np.r_[True, w[1:] != w[:-1]]]; w = np.r_[w[:-1:2], w[-1]]
    al = lambda q, s_: nd.gaussian_filter1d(q, s_, axis=0, mode="nearest"); v = al(p.x[w], .8); v[0], v[-1] = p.x[w[0]], p.x[w[-1]]; n = unidad(al(t.n[w], 2.)); tg = al(np.gradient(v, axis=0), 1.5); d = unidad(np.cross(tg, n)); c = p.x[vecino_adentro(p, ("frente", "espalda"))[w]]
    d *= np.sign(((v - c) * d).sum(1).mean()); d = unidad(al(d, 2.)); s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(v, axis=0), axis=1))]; L = s_ / s_[-1]; e = np.minimum(s_, s_[-1] - s_); ad = np.clip(1 - e / .075, 0, 1)[:, None]; esc = (t.m.c["alto"] / 1.75) ** .5
    pie = (.024 - .017 * np.exp(-(e / .09) ** 2)[:, None]) * esc; lar = (.050 + .046 * ad) * esc; su = unidad(d + n * .25); ca = unidad(-d + n * .25); lado = unidad(tg) * np.where(L < .5, 1, -1)[:, None]
    p1 = v + su * pie; p2 = p1 + n * .006; p3 = p2 + ca * lar * .5 + lado * ad * .006; p4 = p2 + ca * lar + lado * ad * .016; ar = cKDTree(p.x)
    def afuera(q, h):
        for _ in range(3): dd, i = ar.query(q, 6); k = np.exp(-(dd / .012) ** 2) + 1e-9; k /= k.sum(1, keepdims=True); no = unidad((t.n[i] * k[..., None]).sum(1)); al_ = ((q[:, None] - p.x[i]) * t.n[i]).sum(2); f = np.clip(h - (al_ * k).sum(1), -.02 * (e < .09), .03); q = q + no * f[:, None]
        return al(q, .8) if h else q
    p3, p4 = afuera(p3, .009), afuera(p4, .008); nh = unidad(np.cross(np.gradient(p3, axis=0), p2 - p4)); nh *= np.sign((nh * n).sum(1).mean()); fi = [(p3 - nh * .003, -nh, .4), (p4 - nh * .003, -nh, .5), (p4, unidad(nh + ca * .5), .95), (p3, nh, 1.), (p2, unidad(nh + su), 1.), (p1, su, .9), (v, -n, .55)]
    C = C_CUELLO; z = [.5, 0, .0, .4, .72, .78, 1]; uv = np.stack([np.stack([(C[0] + L * C[2]) / S, np.full(len(w), (C[1] + (1 - k) * C[3]) / S)], -1) for k in z]); ao = np.clip(t.ao[w] * 1.05, .6, 1)
    t.out.grilla(np.stack([q[0] for q in fi]), np.stack([q[1] for q in fi]), uv, np.stack([t.W[w]] * 7), np.stack([ao * q[2] for q in fi]))


def tapeta(t, p, f0, f1):
    """Tira de los botones, sobre el borde del paño A; tapa un poco el otro lado."""
    f = np.arange(f1, f0 - 1, -2.); ed = t.en("frenteA", f, np.full(len(f), MED * 1.)); q = t.en("frenteA", f, np.full(len(f), MED - 2.)); u = unidad(ed["v"] - q["v"]); c = {k: t.en("frenteA", f, np.full(len(f), MED - k)) for k in (2.4, 1.2)}
    n = ed["n"]; pe = [(c[2.4]["v"], c[2.4]["n"] - u, .7, 0), (c[2.4]["v"] + c[2.4]["n"] * .003, c[2.4]["n"], .95, .05), (c[1.2]["v"] + c[1.2]["n"] * .0045, c[1.2]["n"], 1, .4), (ed["v"] + n * .005, n, 1, .7), (ed["v"] + u * .009 + n * .0045, n + u * .4, 1, .97), (ed["v"] + u * .010 + n * .0015, u, .7, 1), (ed["v"] - u * .004 - n * .001, -n, .4, .8)]
    C = C_TAPETA; L = np.linspace(1, 0, len(f)); uv = np.stack([np.stack([(C[0] + L * C[2]) / S, np.full(len(f), (C[1] + k[3] * C[3]) / S)], -1) for k in pe])
    t.out.grilla(np.stack([k[0] for k in pe]), np.stack([unidad(k[1]) for k in pe]), uv, np.stack([ed["W"]] * 7), np.stack([ed["ao"] * k[2] for k in pe]))


def terminar_camisa(n, p, m):
    k = CAMISA[n]; ci = k["cierre"]; abierta = ci in ("musculosa", "piel"); U = dict(uv_torso("camisa")); U["frenteA"], U["frenteB"] = U["frente"][:, :MED + 1], U["frente"][:, MED:]; t = Tela(p, m, pesos_torso(p, m), U); o = t.out
    for q in ("frenteA", "frenteB", "espalda"): t.panel(q); t.borde(q, FB - 1, FB - 4, grueso=.004, hondo=.02)
    if ci != "prendida": t.borde("frenteA", MED, MED - 3, c=slice(None, None, -2), eje=1, hondo=.018); t.borde("frenteB", 0, 3, eje=1, hondo=.018)
    for l in ("Der", "Izq"):
        q = "manga" + l; t.panel(q); t.borde(q, FM - 1, FM - 3, grueso=.004, hondo=.02)
        if n == "enano": a, b = np.meshgrid([FM - 7., FM - 5., FM - 3., FM - 1.], np.linspace(0, 2 * AB - 2, 25), indexing="ij"); t.parche(q, a, b, .008, C_PUNO, S, lomo=.35)
    cuello_camisa(t, p); tapeta(t, p, 0, FB - 1); a, b = np.meshgrid(np.linspace(19, 33, 6), np.linspace(9, 20, 6), indexing="ij"); t.parche("frenteA", a, b, .0035, C_BOLSILLO, S, lomo=.3)
    fb = np.array(BOTONES, float); r = t.en("frenteB", fb, np.full(6, 1.)) if abierta else t.en("frenteA", fb, np.full(6, MED - .4)); botones(o, r["v"] + r["n"] * (.001 if abierta else .0052), r["n"], r["W"], .0078, C_BOTON, S, .003)
    if p.dentro is not None:
        d = p.dentro; C = C_INTERIOR; u = R.uv_torso("musculosa")["frente"]; mi, ma = u.reshape(-1, 2).min(0), u.reshape(-1, 2).max(0); uv = (np.array(C[:2]) + 4 + (u - mi) / (ma - mi) * (np.array(C[2:]) - 8)) / S; z = Tela(d, m, pesos_torso(d, m, False), {"frente": uv}); z.out = o
        z.panel("frente", 4); z.borde("frente", FB - 1, FB - 4, c=slice(None, None, 4), hondo=.018); ribete(z, vuelta_cuello(d, z), .012, (C[0] + 4, C[1] + 8, C[2] - 8, 12), paso=2, hacia=vecino_adentro(d, ("frente", "espalda")))
        ta = tapado_torso(n, k, d, m, 0); ta.update(tapado_torso(n, k, p, m, k["manga"], True))
    else:
        ta = tapado_torso(n, k, p, m, k["manga"], abierta)
        if ci == "tirante": ta["costado"] = ta.pop("tronco") + [.07]   # entre botón y botón se ve la panza: solo se tapa a los lados
        if ci == "tirante": ta["axila"] = [ta["costado"][1] - .02, .94, .12]   # la piel de la sisa asomaba al cruzar los brazos
    parte = o.parte(); dat = dict(colores=["#5f8a86", "#d8c493", "#b9523a"], tapado=ta); P.guardar_prenda("torso_camisa", n, {"tela": parte}, dat); return parte


def _uno(n):
    t0 = time.time(); p = camisa(n); q = terminar_camisa(n, p, p.m_); print(n, "camisa tri", len(q["tri"]), "vel %.4f" % p.vel, "t %.1f" % (time.time() - t0), flush=True); return n, q


if __name__ == "__main__":
    from multiprocessing import get_context
    ar = sys.argv[1:]; foto = ar[ar.index("--foto") + 1] if "--foto" in ar else None; cu = [a for a in ar if a in P.CUERPOS] or P.CUERPOS
    with get_context("spawn").Pool(6) as pool: G = pool.map(_uno, cu, 1)
    if foto: vista(G, foto, giros=(0, -1.57, 3.14), alto=560, ancho=.85, y0=.35, y1=1.6)
