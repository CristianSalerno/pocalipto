"""Capucha del traje para la planta: grande y rígida, con una ventanita y dos filtros. Entra cualquier cabeza.
python3 cabeza_nuclear.py [textura] [malla]"""
import sys
from cabeza_invierno import *
import nuclear_textura as NT
import invierno_textura as IT
S = 1024; ZC = -.088
VEN = (.092, 1.578, 1.690, .026)   # ventana: medio ancho, abajo, arriba, redondeo


def perfil(y):
    """medio ancho y medio fondo de la capucha a cada altura: campana arriba, cuello suelto y vuelo sobre los hombros"""
    ys = [1.425, 1.450, 1.480, 1.515, 1.560, 1.620, 1.680, 1.730]; ax = np.interp(y, ys, [.160, .148, .134, .137, .149, .155, .152, .143]); az = np.interp(y, ys, [.166, .153, .142, .152, .170, .176, .172, .161])
    t = np.clip((y - 1.730) / .112, 0, 1); d = np.sqrt(np.maximum(1 - t ** 2.3, 0)); return ax * d, az * d


def punto(az, y, suma=0.):
    a, b = perfil(y); e = 2.35; s, c = np.sin(az), np.cos(az); r = (np.abs(s) ** e + np.abs(c) ** e) ** (-1 / e)
    X = np.stack([s * r * (a + suma), y, ZC - c * r * (b + suma)], -1); return X


def en_ventana(x, y):
    """distancia con signo al borde de la ventana (negativa adentro)"""
    w, y0, y1, r = VEN; qx = np.abs(x) - (w - r); qy = np.abs(y - (y0 + y1) / 2) - ((y1 - y0) / 2 - r); return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def az_de(x, y):
    """el ángulo que cae en ese ancho (de frente)"""
    g = np.linspace(-1.35, 1.35, 541); y = np.broadcast_to(y, np.shape(x)); return np.array([np.interp(q, punto(g, np.full_like(g, v))[:, 0], g) for q, v in zip(np.ravel(x), np.ravel(y))]).reshape(np.shape(x))


def capucha():
    az = np.unique(np.r_[np.linspace(-np.pi, -.95, 20), np.linspace(-.95, .95, 41), np.linspace(.95, np.pi, 20)]); ang = np.linspace(0, np.pi / 2, 11); ys = np.r_[1.730 + .112 * np.cos(ang) ** (2 / 2.3), np.linspace(1.730, 1.550, 27)[1:], np.linspace(1.550, 1.425, 13)[1:]]
    A, Y = np.meshgrid(az, ys, indexing="ij"); X = punto(A, Y); d = X - np.stack([0 * Y, np.minimum(Y, 1.70), 0 * Y + ZC], -1); d /= np.linalg.norm(d, axis=-1, keepdims=True)
    sd = np.where(np.abs(A) < 1.3, en_ventana(X[..., 0], Y), 1.); lejos = suave(.020, .055, sd)
    q = lejos * (.0055 * ruido3(X, .10, 3) + .0025 * ruido3(X, .045, 5)) + .006 * suave(1.55, 1.47, Y) * np.sin(A * 9 + 1) * suave(1.425, 1.46, Y) * .8 - .006 * np.exp(-((Y - 1.487) / .010) ** 2); X = X + d * q[..., None]; X[-1] = X[0]
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(X[len(az) // 2], axis=0), axis=1))]; v = L / L[-1] * .70; u = (az + np.pi) / (2 * np.pi)
    cap = Te.malla(X, np.stack(np.broadcast_arrays(u[:, None], v[None]), -1), True, False, np.stack([0 * Y, np.minimum(Y, 1.70), 0 * Y + ZC], -1))
    vv = cap["v"]; s = np.where(vv[:, 2] < ZC, en_ventana(vv[:, 0], vv[:, 1]), 1.); cap["tri"] = cap["tri"][~(s[cap["tri"]] < .010).all(1)]
    # marco negro de goma, grueso, alrededor de la ventana
    w, y0, y1, r = VEN; th = np.linspace(0, 2 * np.pi, 73); esq = lambda k: np.stack([np.sign(np.round(np.cos(th), 6)) * (w - r) + np.cos(th) * (r + k), (y0 + y1) / 2 + np.sign(np.round(np.sin(th), 6)) * ((y1 - y0) / 2 - r) + np.sin(th) * (r + k)], -1)
    anillos = [(-.004, -.006), (-.004, .007), (.000, .0115), (.008, .0125), (.016, .0100), (.021, .004), (.021, -.004)]; G = []
    for k, alto in anillos: e = esq(k); e[-1] = e[0]; G.append(punto(az_de(e[:, 0], e[:, 1]), e[:, 1], alto))
    G = np.stack(G, 1); cen = np.array([0, (y0 + y1) / 2, ZC]); marco = Te.malla(G, np.stack(np.meshgrid(np.linspace(0, 1, 73), np.linspace(.715, .775, len(anillos)), indexing="ij"), -1), True, False, None if False else (G[:, 2:4].mean(1, keepdims=True) * [1, 1, 1] + [0, 0, .02]))
    partes = [cap, marco]
    # tornillos del marco
    for x, y in ((0, y1 + .012), (0, y0 - .012), (w + .012, (y0 + y1) / 2), (-w - .012, (y0 + y1) / 2)):
        partes.append(cilindro(punto(az_de(np.array([x]), np.array([y])), np.array([y]), .0115)[0], normal(x, y), [(.0062, -.003), (.0062, .0022), (.0048, .0034), (.0005, .0036)], (.50, .80, .62, .84), 11))
    # filtros en los cachetes: base negra, cartucho y tapa con el trébol
    for lado in (-1, 1):
        y = np.array([1.532]); a = np.array([lado * .80]); c = punto(a, y)[0]; n = np.array([lado * .72, -.20, -.70]); n /= np.linalg.norm(n)
        partes.append(cilindro(c, n, [(.034, -.014), (.036, .010), (.032, .014), (.032, .018)], (.50, .80, .98, .84), 25)); partes.append(cilindro(c, n, [(.041, .016), (.044, .020), (.044, .046), (.041, .050)], (.50, .86, .98, .98), 29)); partes.append(tapa_redonda(c + n * .050, n, .0415, (.02, .80, .20, .98), 29))
    # la válvula de abajo de la ventana
    y = np.array([1.535]); c = punto(np.zeros(1), y)[0]; partes.append(cilindro(c, normal(0, 1.535), [(.020, -.008), (.021, .007), (.017, .011), (.017, .006), (.0005, .006)], (.50, .80, .80, .84), 21))
    # vidrio apenas curvo, un poco hundido
    gx, gy = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(-1, 1, 13), indexing="ij"); bx, by = gx * (w + .004), (y0 + y1) / 2 + gy * ((y1 - y0) / 2 + .004); V = punto(az_de(bx, by), by, .001); vid = Te.malla(V, np.stack([gx * .5 + .5, .5 - gy * .5], -1), False, False, np.array([0, 1.63, ZC]))
    q = vid["v"]; vid["tri"] = vid["tri"][~(en_ventana(q[:, 0], q[:, 1])[vid["tri"]] > .012).any(1)]
    p = K.juntar(*partes); propio = .35; anclar(p, propio); anclar(vid, propio)
    print("capucha", len(p["tri"]), "vidrio", len(vid["tri"]), "mm a la piel:", [f"{cu}/{ca} {1000 * K.dist(cu, ca)(K.acomodar(p, cu, ca)).min():.1f} vidrio {1000 * K.dist(cu, ca)(K.acomodar(vid, cu, ca)).min():.1f}" for cu, ca in K.PARES])
    P.guardar_pieza("sombrero_nuclear", {"tela": p, "vidrio": vid}, {"vidrio": ["vidrio"], "colores": ["#ffffff"], "pelo": "nada", "barba": "nada"}); return p, vid


def normal(x, y):
    e = 1e-3; f = lambda x, y: punto(az_de(np.array([x]), np.array([y])), np.array([y]))[0]; n = np.cross(f(x + e, y) - f(x - e, y), f(x, y + e) - f(x, y - e)); n /= np.linalg.norm(n); return n * np.sign(n @ (f(x, y) - [0, y, ZC]))


def base(n): b = np.cross([0, 1., 0], n); b /= np.linalg.norm(b); return b, np.cross(n, b)


def cilindro(c, n, pr, caja, na):
    b, t = base(n); a = np.linspace(0, 2 * np.pi, na); r = np.array([q[0] for q in pr]); h = np.array([q[1] for q in pr]); X = c + (b * np.cos(a)[:, None] + t * np.sin(a)[:, None])[:, None] * r[None, :, None] + n * h[None, :, None]; X[-1] = X[0]
    return Te.malla(X, np.stack(np.meshgrid(np.linspace(caja[0], caja[2], na), np.linspace(caja[1], caja[3], len(pr)), indexing="ij"), -1), True, False, c - n * .004 + n * np.minimum(h, .03)[None, :, None] * .8)


def tapa_redonda(c, n, r, caja, na):
    b, t = base(n); a = np.linspace(0, 2 * np.pi, na); rr = np.array([1., .9, .86, .45, .02]); h = np.array([0, .002, -.001, -.0005, 0]); w = (b * np.cos(a)[:, None] + t * np.sin(a)[:, None])[:, None]; X = c + w * (rr * r)[None, :, None] + n * h[None, :, None]; X[-1] = X[0]; m = ((caja[0] + caja[2]) / 2, (caja[1] + caja[3]) / 2); k = (caja[2] - caja[0]) / 2
    # visto de afuera la derecha es -b
    return Te.malla(X, np.stack([m[0] - np.cos(a)[:, None] * rr * k, m[1] - np.sin(a)[:, None] * rr * k], -1), True, False, c - n * .05)


def textura():
    L = IT.Lienzo(S, 53); NT.tela(L, .4); fila = lambda v: v * S
    m = L.caja(0, 0, S, 717); NT.costura_sellada(L, [IT.franja(150, 150)], 7); NT.costura_sellada(L, [IT.linea(L, 256, 150, 256, 717)], 6); NT.costura_sellada(L, [IT.linea(L, 768, 150, 768, 717)], 6)
    NT.trebol(L, 512, 178, 30); NT.trebol(L, 0, 330, 74); NT.cinta(L, 0, 584, S, 26); L.dobladillo(IT.franja(714, 714), (0, -1), 10)
    g = L.caja(0, 724, S, 78); L.zona(g, 1); L.mezclar(g, (.80, .80, .80)); L.rug = L.rug * (1 - g) + .5 * g; L.alto *= 1 - g
    for x, y, w, h in ((0, 802, 230, 222), (500, 808, 524, 62), (500, 872, 524, 152)): c = L.caja(x, y, w, h); L.zona(c, 1); L.mezclar(c, (.84, .84, .84)); L.rug = L.rug * (1 - c) + .45 * c; L.alto *= 1 - c
    a = L.caja(500, 918, 524, 40); L.zona(a, 0); L.mezclar(a, NT.AMARILLA); r = L.caja(500, 872, 524, 152); L.alto += r * 1.6 * (np.sin(L.x * .30) > 0) * (1 - a); NT.trebol(L, .11 * S, .89 * S, 84)
    L.usar(.16, (.72, .70, .62)); L.manchas(8, 40, .26, (.70, .66, .54), 9); L.salpicar(24, 5, tam=(1, 3), fuerza=.4); NT.hornear(L); L.guardar("sombrero_nuclear", 1.4, IT.CARPETA)


if __name__ == "__main__":
    q = sys.argv[1:] or ["textura", "malla"]
    if "textura" in q: textura()
    if "malla" in q:
        p, v = capucha()
        from ropa_tela import hoja
        import invierno_comun as I
        gr = []
        for cu, ca in K.PARES:
            h = P.cabeza(cu, ca); f = lambda x, col: (x["v"].astype(float), x["n"].astype(float), x["tri"], col); a = K.acomodar(p, cu, ca); a = a["v"] if isinstance(a, dict) else a
            gr.append([(h["v"].astype(float), h["n"].astype(float), h["tri"], (.85, .62, .5)), (np.asarray(a, float), p["n"].astype(float), p["tri"], np.where((p["uv"][p["tri"][:, 0], 1] > .71)[:, None], (.25, .25, .28), (.95, .93, .86)))])
        I.hoja(gr, "/private/tmp/claude-501/s/008486730769/scratchpad/c.png", giros=(.35, 1.3), alto=420, ancho=1.)
