"""Short, jean y jogging para los seis cuerpos.  python3 ropa_piernas.py [short|jean|jogging] [cuerpos...] [--foto archivo]"""
from ropa_tela import *
from ropa_final import *
from ropa_torso import corte

# cintura: altura adelante, al costado y atrás (partes del alto). Al gordo y a la gorda les va DEBAJO de la panza.
CINTURA = dict(neutro=(.538, .553, .566), gordo=(.497, .532, .565), flaco=(.546, .552, .560), enano=(.432, .450, .462), gorda=(.497, .538, .566), flaca=(.535, .545, .552))
# vuelo: cadera; pierna: muslo; boca: ancho de abajo contra el del muslo; bajo: desde la rodilla (parte del alto)
SHORT = dict(neutro=dict(vuelo=1.07, pierna=1.16, boca=.98, bajo=.0), gordo=dict(vuelo=1.03, pierna=1.08, boca=.88, bajo=-.012), flaco=dict(vuelo=1.35, pierna=1.75, boca=1.0, bajo=-.012),
             enano=dict(vuelo=1.10, pierna=1.28, boca=.96, bajo=-.075), gorda=dict(vuelo=1.03, pierna=1.05, boca=.86, bajo=.01), flaca=dict(vuelo=1.30, pierna=1.65, boca=1.0, bajo=.0))
# largos: ruedo = vuelta del borde de abajo (m); sobra = cuánta tela de más tiene la pierna de largo (hace los pliegues sobre el calzado)
JEAN = dict(neutro=dict(vuelo=1.06, pierna=1.13, ruedo=.46, sobra=1.05), gordo=dict(vuelo=1.03, pierna=1.06, ruedo=.50, sobra=1.07), flaco=dict(vuelo=1.32, pierna=1.55, ruedo=.47, sobra=1.05),
            enano=dict(vuelo=1.10, pierna=1.24, ruedo=.47, sobra=1.05), gorda=dict(vuelo=1.03, pierna=1.04, ruedo=.46, sobra=1.07), flaca=dict(vuelo=1.26, pierna=1.45, ruedo=.45, sobra=1.05))
JOGGING = dict(neutro=dict(vuelo=1.12, pierna=1.25, ruedo=.31, sobra=1.05), gordo=dict(vuelo=1.05, pierna=1.12, ruedo=.31, sobra=1.05), flaco=dict(vuelo=1.38, pierna=1.75, ruedo=.31, sobra=1.05),
               enano=dict(vuelo=1.16, pierna=1.36, ruedo=.31, sobra=1.05), gorda=dict(vuelo=1.05, pierna=1.10, ruedo=.31, sobra=1.05), flaca=dict(vuelo=1.32, pierna=1.65, ruedo=.31, sobra=1.05))
C, K, F, FL = 49, 27, 61, 93


def con_calzado(m, cam):
    """El pantalón largo va por fuera de las zapatillas y de las botas."""
    g = cam.g.copy()
    for q in ("zapatillas", "botas"):
        f = os.path.join(CACHE, f"pies_{q}_{m.nombre}.npz")
        if os.path.exists(f): d = np.load(f); g = np.minimum(g, solido(m, d["x"], d["t"], m.torso_exacto).g)
    return m.cuerpo.con(g)


def pierna_corte(m, y, lado=1, campo=None):
    X, Y, Z = m.cuerpo.ejes(); j = int(round((y - Y[0]) / m.PASO)); g = (campo or m.torso_exacto).g[:, j] < 0; a, b = np.nonzero(g); ok = X[a] * lado > 0; q = np.c_[X[a[ok]], Z[b[ok]]]
    h = q[ConvexHull(q).vertices]; return np.linalg.norm(h - np.roll(h, 1, 0), axis=1).sum(), (h.min(0) + h.max(0)) / 2, h.min(0), h.max(0)


from scipy.spatial import ConvexHull


def entrepierna(m):
    X, Y, Z = m.cuerpo.ejes(); i = int(round(-X[0] / m.PASO)); hay = (m.torso_exacto.g[i] < 0).any(1); a = m.art["MusloDer"][1]
    j = np.nonzero((Y < a + .02) & (Y > a - .30) & ~hay)[0]; return Y[j.max()] if len(j) else a - .085


def campo_piernas(m):
    """Cuerpo sin brazos: arriba de la entrepierna sin huecos (cola, ombligo), abajo exacto."""
    g = m.torso_exacto.g; h = m.PASO; X, Y, Z = m.cuerpo.ejes(); e = entrepierna(m); gordos = m.nombre in ("gordo", "gorda")
    # cada rebanada horizontal, envuelta: la tela va recta de un muslo al otro y de un cachete al otro
    lleno = g < 0; sol = lleno.copy(); QX, QZ = np.meshgrid(X, Z, indexing="ij"); pts = np.c_[QX.ravel(), QZ.ravel()]
    for j in np.nonzero((Y > e - .01) & (Y < m.art["MusloDer"][1] + .25))[0]:
        q = np.argwhere(lleno[:, j]); q = np.c_[X[q[:, 0]], Z[q[:, 1]]]; E = ConvexHull(q).equations; sol[:, j] = (pts @ E[:, :2].T + E[:, 2] <= 1e-6).all(1).reshape(QX.shape)
    d = (nd.distance_transform_edt(~sol) - nd.distance_transform_edt(sol)).astype(np.float32) * h; c = nd.gaussian_filter(cerrar(nd.gaussian_filter(d, 1.), h, .07 if gordos else .16), 1.2)
    w = suave(e - .005, e + .075, Y)[None, :, None]; return m.cuerpo.con(np.minimum(c * w + g * (1 - w), g))


def largo_anillo(q): return np.linalg.norm(np.diff(q, axis=0), axis=1).sum()


def molde_pierna(m, t, cam, filas=F, yb=None, tiro=.018, anchos=None):
    """La mitad derecha (+X): columnas de adelante → costado → atrás. Devuelve posiciones (filas, C, 3), con las medidas de la tela."""
    alto = m.c["alto"]; yF, yS, yB = (alto * k for k in CINTURA[m.nombre]); en = entrepierna(m); yc = en - tiro; c = np.linspace(0, 1, C); P_ = np.zeros((filas, C, 3))
    peso = np.cos(np.pi * c); yw = lambda f, s, b: s + np.where(c < .5, (f - s), (b - s)) * np.abs(peso) ** 1.6
    Pg, cen, lo, hi = pierna_corte(m, yc - .02); PB = Pg * t["pierna"] * t.get("muslo", 1.0)
    n_panza = m.nombre in ("gordo", "gorda")
    def lazo(cx, cz, per, xmin):
        r = per / 2 / np.pi; rx = min(r, cx - xmin); lo_, hi_ = r * .5, r * 2.5
        for _ in range(30):
            rz = (lo_ + hi_) / 2; q = np.c_[cx - rx * np.cos(2 * np.pi * c), cz - rz * np.sin(2 * np.pi * c)]; lo_, hi_ = (rz, hi_) if largo_anillo(q) < per else (lo_, rz)
        return q
    cx = max(cen[0], PB / 2 / np.pi * .85); LB = lazo(cx, cen[1], PB, 0.); LB[:, 0] -= LB[0, 0]
    xm = np.array([.01, cen[0] * .8, cen[0] * 1.15]); suelta = []
    for i in range(K):
        u = i / (K - 1); y = yw(yF + (yc - yF) * u, yS + (yc - yS) * u, yB + (yc - yB) * u); ym = max(yS + (yc - yS) * u, en + .02); gy, hw, _, _ = corte(cam, ym)
        zf = np.nanmin(m.frente(cam, xm, np.full(3, max(y[0], en + .015)))) - .008; zb = np.nanmax(m.frente(cam, xm, np.full(3, max(y[-1], en + .015)), atras=True)) + .008
        if n_panza and u > 0: zf = max(zf, zf0 + .0)      # la panza no empuja el molde: la tela sale de la cintura, por debajo
        if i == 0: zf0 = zf
        zm, b = (zf + zb) / 2, (zb - zf) / 2; ob = gy / 2 * (1 + (t["vuelo"] - 1) * suave(0, .35, u)) ; a0, a1 = hw * .6, hw * 2.6
        for _ in range(30):
            a = (a0 + a1) / 2; q = np.c_[a * np.sin(np.pi * c) ** .8, zm - b * (1 + (t["vuelo"] - 1) * .7 * suave(0, .35, u)) * np.cos(np.pi * c)]; a0, a1 = (a, a1) if largo_anillo(q) < ob else (a0, a)
        s = suave(.62, 1., u); P_[i, :, 0] = q[:, 0] * (1 - s) + LB[:, 0] * s; P_[i, :, 2] = q[:, 1] * (1 - s) + LB[:, 1] * s; P_[i, :, 1] = y
    largo = "ruedo" in t; yb = yb if yb is not None else alto * .062 if largo else m.art["RodillaDer"][1] + t["bajo"] * alto
    for i in range(K, filas):
        u = (i - K + 1) / (filas - K)
        if largo: u = .55 * u + .45 * (1 - (1 - u) ** 1.7)        # más filas cerca del pie, donde se amontona
        y = yc + (yb - yc) * u; pg, ce, l, h = pierna_corte(m, max(y, .135) if largo else y, 1, cam if largo and y < .3 else None)
        if largo: per = max(np.interp(u, [0, .5, 1], [PB, (PB + t["ruedo"]) * .5, t["ruedo"]]) if anchos is None else np.interp(u, anchos[0], [PB * k if k > .9 else t["ruedo"] for k in anchos[1]]), pg + (.02 if anchos is None else .006))
        else: per = max(PB * (1 + (t["boca"] - 1) * u), pg + .025)
        r = per / 2 / np.pi; w = suave(0, .25, u)
        P_[i, :, [0, 2]] = (LB * (1 - w) + lazo(max(ce[0], r * .8 + .004), ce[1], per, .004) * w).T; P_[i, :, 1] = y
    Q = nd.gaussian_filter1d(P_, 1.8, axis=0, mode="nearest"); Q[0] = P_[0]; Q[:K, [0, -1], 0] = 0; Q[K - 1:, 0] = Q[K - 1:, -1] = (Q[K - 1:, 0] + Q[K - 1:, -1]) / 2; return Q


def cintura_en_cuerpo(m, cam, fila, sep=.006):
    """Lleva la fila de la cintura a la piel: desde el centro hacia afuera, primera salida."""
    zc = (fila[0, 2] + fila[-1, 2]) / 2; c = np.stack([np.zeros(len(fila)), fila[:, 1], np.full(len(fila), zc)], 1); a = np.linspace(0, np.pi, 241); d = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1); r = np.linspace(.04, .42, 380)
    yy = np.interp(a, np.linspace(0, np.pi, len(fila)), fila[:, 1]); q = np.stack([d[:, 0:1] * r, np.repeat(yy[:, None], 380, 1), zc + d[:, 2:] * r], -1); f = cam(q) > sep; k = f.argmax(1); p = q[np.arange(241), k]
    p[:, 1] = yy; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; o = np.linspace(0, s[-1], len(fila)); return np.stack([np.interp(o, s, p[:, j]) for j in range(3)], 1)


def coser_pantalon(P_, sobra=1.):
    I_ = P_ * [-1, 1, 1]; Q = P_.copy(); y0 = P_[K:K + 1, :, 1]; Q[K:, :, 1] = y0 + (P_[K:, :, 1] - y0) * sobra; p = Prenda([Molde("Der", Q, P_, False), Molde("Izq", Q * [-1, 1, 1], I_, True)])
    for c in (0, -1): p.coser(p.id("Der", slice(0, K), c), p.id("Izq", slice(0, K), c))
    for q in ("Der", "Izq"): p.coser(p.id(q, slice(K - 1, None), 0), p.id(q, slice(K - 1, None), -1))
    return p


def pantalon(n, T, tipo="short", pasos=2600):
    t = T[n]; m = Maniqui(n); cam = campo_piernas(m); cam = con_calzado(m, cam) if tipo != "short" else cam; P_ = molde_pierna(m, t, cam, **TIPOS[tipo][1](m, t)); cin = cintura_en_cuerpo(m, cam, P_[0]); w = suave(4, 0, np.arange(5))[:, None, None]
    P_[:5] += (cin - P_[0]) * w; p = coser_pantalon(P_, t.get("sobra", 1.)); p.armar(); N = p.N; fij = np.full((N, 3), 1e9); fu = np.zeros(N)
    for i in range(3):       # la pretina queda firme sobre el cuerpo
        for q, s in (("Der", 1), ("Izq", -1)): h = p.w[p.id(q, i)]; fij[h] = P_[i] * [s, 1, 1]; fu[h] = .5
    if tipo == "jogging":                     # el puño aprieta el tobillo y no baja: la pierna se embolsa encima
        for i in range(P_.shape[0] - 6, P_.shape[0]):
            for q in ("Der", "Izq"): h = p.w[p.id(q, i)]; fij[h, 1] = P_[i, :, 1]; fu[h] = .3
    me = np.zeros(N); me[p.w[p.id("Der", slice(K, None)).ravel()]] = 1; me[p.w[p.id("Izq", slice(K, None)).ravel()]] = -1
    p.simular([cam], .006, None, (fij, fu), pasos=pasos, dt=1 / 900., g=3.2, freno=.994, roce=.35 if tipo != "jogging" else .12, medio=me); p.m_ = m; p.info = {}; return p


# ------------------------------------------------------------------ terminación
S = 1024
LARGO = dict(short=560, jean=800, jogging=800)      # alto en la textura
XI, XD, YP, AP = 12, 480, 52, 458                    # paños: izquierdo (dado vuelta) y derecho; las dos delanteras quedan juntas al medio
_uv = {}


def uv_piernas(tipo, filas):
    """La misma para los seis: medidas del neutro."""
    if tipo not in _uv:
        T, extra = TIPOS[tipo]; m = Maniqui("neutro"); q = molde_pierna(m, T["neutro"], campo_piernas(m), **extra(m, T["neutro"])); s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q[:, 24], axis=0), axis=1))]; _uv[tipo] = s_ / s_[-1]
    v = YP + _uv[tipo] * (LARGO[tipo] - 0); u = np.linspace(0, 1, C); r = {}
    for q, x in (("Der", XD + 4 + u * AP), ("Izq", XI + (1 - u) * AP)): r[q] = np.stack(np.broadcast_arrays(x[None], v[:, None]), -1) / S
    return r


def pesos_pierna(p, m):
    lado = np.zeros(p.N)
    for q, s_ in (("Der", 1), ("Izq", -1)): lado[p.w[p.id(q, slice(K + 1, None)).ravel()]] = s_
    base = m.brazo < .3; W = np.zeros((p.N, 12))
    for s_ in (0, 1, -1):
        i = lado == s_; W[i] = pesos_de(m, p.x[i], base & (m.v[:, 0] * s_ >= -.0) if s_ else base)
    W = alisar(p.vecinos(), W, 8)
    if m.nombre in ("gordo", "gorda"):       # la pretina no se va con el muslo: se queda en la cadera, debajo de la panza
        k = np.ones(p.N)
        for q in ("Der", "Izq"):
            for i in range(14): k[p.w[p.id(q, i)]] = .25 + .75 * float(suave(3, 14, i))
        for h in ("MusloDer", "MusloIzq"): W[:, H["Cadera"]] += W[:, H[h]] * (1 - k); W[:, H[h]] *= k
    return W


def malla_g(a, b, n): return np.linspace(a, b, n)


def terminar_pantalon(n, tipo, p, m):
    if tipo == "jogging":                     # el puño, sin quiebres
        w = np.zeros(p.N); F_ = p.m["Der"].f; w[p.w[np.r_[p.id("Der", slice(F_ - 6, None)).ravel(), p.id("Izq", slice(F_ - 6, None)).ravel()]]] = 1; q = alisar(p.vecinos(), p.x, 8); p.x = p.x + (q - p.x) * w[:, None] * [1, .3, 1]
    alto = m.c["alto"]; F_ = p.m["Der"].f; t = Tela(p, m, pesos_pierna(p, m), uv_piernas(tipo, F_)); o = t.out; ps = 5
    base = p.x.copy(); w = np.zeros(p.N)
    for q in ("Der", "Izq"): w[p.w[p.id(q, slice(0, ps)).ravel()]] = 1
    p.x = p.x + t.n * (.003 * w)[:, None]                                           # la pretina sobresale
    ult = F_ - 1
    for q in ("Der", "Izq"):
        t.panel(q); t.borde(q, 0, 2, grueso=.005, hondo=.02); t.borde(q, ult, ult - 2, grueso=.005, hondo=.025 if tipo != "jogging" else .007)
    X0 = 948; ch = (C - 1) / 2
    def par(F0, F1, C0, C1, nf, nc, h, caja, **k):
        a, b = np.meshgrid(np.linspace(F0, F1, nf), np.linspace(C0, C1, nc), indexing="ij")
        return [t.parche(q, a, b, h, caja, S, **k) for q in ("Der", "Izq")]
    if tipo == "short":
        yb = 640; dy = np.linalg.norm(np.diff(t.g("Der", "v")[K:, 24], axis=0), axis=1).mean(); dx = np.linalg.norm(np.diff(t.g("Der", "v")[K + 8, 16:33], axis=0), axis=1).mean(); an = min(.165 * (alto / 1.78) ** .7 / dx / 2, 11.5); al = min(.175 * (alto / 1.78) ** .7 / dy, F_ - K - 9)
        par(K + 1.5, K + 1.5 + al, 24 - an, 24 + an, 5, 5, .011, (20, yb, 200, 210), lomo=.45); par(K - .5, K + 1.5 + al * .34, 24 - an - .4, 24 + an + .4, 3, 5, .0165, (20, yb + 225, 200, 80), lomo=.3)
        par(8, 22, 34, 46, 8, 7, .003, (240, yb, 170, 180), lomo=0)
        # cinturón
        for q in ("Der", "Izq"):
            a, b = np.meshgrid([1., 2., 4.], np.linspace(0, C - 1, 25), indexing="ij"); t.parche(q, a, b, .006, (430, yb, 560, 36), S, lomo=.5)
        a, b = np.meshgrid([.3, 2.5, 4.7], [0., 2.2], indexing="ij"); [t.parche(q, a, b, .0105, (c0, yb + 50, an_, 50), S, lomo=.2) for q, c0, an_ in (("Der", 480, 40), ("Izq", 478, -40))]
        for c0 in (9, 20, 33, 44): par(-.2, 5.2, c0 - .7, c0 + .7, 2, 2, .0085, (560, yb + 50, 20, 50), lomo=0)
        if n == "enano": par(F_ - 9, F_ - 1, 0, C - 1, 5, 25, .009, (430, yb + 110, 560, 60), lomo=.3)
    if tipo == "jean":
        yb = 868; par(8, 21, 34, 45.5, 7, 7, .003, (20, yb, 150, 140), lomo=0)
        for q in ("Der", "Izq"):
            a, b = np.meshgrid([1., 2., 4.], np.linspace(0, C - 1, 25), indexing="ij"); t.parche(q, a, b, .006, (190, yb, 800, 34), S, lomo=.5)
        a, b = np.meshgrid([.3, 2.5, 4.7], [0., 2.2], indexing="ij"); [t.parche(q, a, b, .0105, (c0, yb + 48, an_, 50), S, lomo=.2) for q, c0, an_ in (("Der", 240, 40), ("Izq", 238, -40))]
        for c0 in (9, 20, 33, 44): par(-.2, 5.2, c0 - .6, c0 + .6, 2, 2, .0085, (310, yb + 48, 20, 50), lomo=0)
        if n == "enano": par(F_ - 15, F_ - 1, 0, C - 1, 6, 25, .010, (350, yb + 60, 640, 70), lomo=.3)
    if tipo == "jogging":
        yb = 868
        for q, c0, l_ in (("Der", 1.6, 13), ("Izq", 1.4, 16)):            # el cordón que cuelga, con su nudo
            f_ = np.linspace(3., l_, 7)[:, None]; an = np.array([[-.45, 0, .45]]); a, b = np.broadcast_arrays(f_, c0 + an + .8 * np.sin(np.linspace(0, 2.4, 7))[:, None]); t.parche(q, a, b, .008, (20, yb, 24, 130), S, lomo=.7)
            a, b = np.meshgrid([l_ - .4, l_ + .3, l_ + 1.], [c0 - .2, c0 + .54, c0 + 1.3], indexing="ij"); t.parche(q, a, b, .013, (20, yb + 60, 24, 30), S, lomo=.7)
    cin = p.x[p.w[p.id("Der", 0)]][:, 1].min(); yb_ = p.x[p.w[p.id("Der", F_ - 1)]][:, 1].min(); art = m.art; g = np.interp(yb_, [art["TobilloDer"][1] if "TobilloDer" in art else .07, art["RodillaDer"][1], art["MusloDer"][1]], [.9, .5, .005])
    b = lambda y: float((y - (art["MusloDer"][1] - .08)) / (art["Cuello"][1] - art["MusloDer"][1] + .08))
    tap = dict(pierna=round(min(cubre(m, p.x[p.w[p.id(q, F_ - 1)]], 1) for q in ("Der", "Izq")) - .05, 3))
    if n not in ("gordo", "gorda"): tap["tronco"] = [0.0, round(b(cin - .03), 3)]
    p.x = base; col = dict(short=["#77734f", "#4a3626", "#8a8a86"], jean=["#4d6076", "#b98a4a", "#8a8a86"], jogging=["#6d7076", "#d8d4c8", "#e6e2d6"])[tipo]
    parte = o.parte(); P.guardar_prenda("piernas_" + tipo, n, {"tela": parte}, dict(colores=col, tapado=tap)); return parte


TIPOS = dict(short=(SHORT, lambda m, t: {}), jean=(JEAN, lambda m, t: dict(filas=FL)), jogging=(JOGGING, lambda m, t: dict(filas=FL, anchos=([0, .5, .80, .925, .935, 1], [1, .98, .92, .84, 0, 0]))))


def _uno(a):
    n, tipo = a; t0 = time.time(); T, extra = TIPOS[tipo]; p = pantalon(n, T, tipo); np.savez(os.path.join(CACHE, f"pant_{tipo}_{n}.npz"), x=p.x, t=p.tri_w); q = terminar_pantalon(n, tipo, p, p.m_)
    print(n, tipo, "tri", len(q["tri"]), "vel %.4f" % p.vel, "t %.1f" % (time.time() - t0), flush=True); return n, q


def vista(R, foto, color=(.6, .62, .5), pose=None, **k):
    G = []
    for n, q in R:
        c = P.cuerpo(n); f = np.concatenate([c["tri"], c["manos"]]); v, w = c["v"], q["v"]
        if pose: v, w = posar(v, c["W"], c["art"], pose), posar(w, q["W"], c["art"], pose)
        G.append([(v, normales(v, f), f, (.85, .6, .45)), (w, normales(w, q["tri"]) if pose else q["n"], q["tri"], np.array(color) * q["col"][q["tri"], :3].mean(1))])
    hoja(G, foto, **k)


if __name__ == "__main__":
    from multiprocessing import get_context
    ar = sys.argv[1:]; foto = ar[ar.index("--foto") + 1] if "--foto" in ar else None; cu = [a for a in ar if a in P.CUERPOS] or P.CUERPOS
    for tipo in [a for a in ar if a in TIPOS] or list(TIPOS):
        with get_context("spawn").Pool(6) as pool: R = pool.map(_uno, [(c, tipo) for c in cu], 1)
        if foto: vista(R, foto, giros=(0, -1.57, 3.14), alto=500, ancho=.85, y0=.0, y1=1.12); vista(R, foto.replace(".png", "_sentado.png"), pose=SENTADO, giros=(0, -1.0), alto=500, ancho=1.0, y0=.0, y1=1.2)
