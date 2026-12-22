"""Sombreros: gorra de camionero gastada (frente alto de espuma, red atrás, visera curva, parche) y gorro de lana con doblez.
El borde va siempre por K.linea_sombrero, que es la misma línea que usa el pelo `aplastado`.   python3 cabeza_sombrero.py [gorra gorro]"""
import os, sys
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K, cabeza_tela as Te
from cabeza_comun import P, suave, mezcla, uni
D = K.dist(); T = 512; rad = np.radians
MEDIO = np.array([0, float(K.linea_sombrero(np.array([0, 0, -.083]))), -.083])


def rayo(dirs, afuera):
    """desde el medio de la cabeza hacia afuera hasta quedar a `afuera` de la piel"""
    r = np.full(dirs.shape[:-1], .15)
    for _ in range(40): r -= (D(MEDIO + dirs * r[..., None]) - afuera) * .7
    return r


def direcciones(az, k):
    """az: 0 = frente, + hacia +X. k: 0 = borde, 1 = arriba de todo"""
    pend = (1.676 - 1.716) / .24; h = np.stack([np.sin(az), -np.cos(az) * pend, -np.cos(az)], -1); h = uni(h); e = k * np.pi / 2; arriba = np.array([0, 1., .10]); return uni(h * np.cos(e)[..., None] + arriba * np.sin(e)[..., None])


# puntos del cráneo que mandan: la pieza se corre, se inclina y se ensancha entera, y un poco sigue a la piel de abajo
MANDAN = np.unique([K.cerca_de(p) for p in [(0, 1.72, -.19), (.04, 1.72, -.18), (-.04, 1.72, -.18), (.078, 1.70, -.12), (-.078, 1.70, -.12), (.08, 1.70, -.06), (-.08, 1.70, -.06), (.05, 1.70, .01), (-.05, 1.70, .01), (0, 1.69, .025), (0, 1.782, -.083), (0, 1.77, -.13), (0, 1.765, -.03), (.05, 1.76, -.083), (-.05, 1.76, -.083)]])


def anclar(p, propio=.55):
    i, w = K.anclas_rectas(p["v"], MANDAN); j, q = P.anclar(p["v"], 6, .05, K.FUERA); s = K.H["v"][K.FUERA]
    p["ancla"] = np.concatenate([i, j], 1); p["ancla_peso"] = np.concatenate([w * (1 - propio), q * propio], 1); return p


def cerrar(nombre, partes, datos):
    p = K.juntar(*partes); anclar(p); m = [f"{cu} {1000 * K.dist(cu, ca)(K.acomodar(p, cu, ca)).min():.1f}" for cu, ca in K.PARES]; print(nombre, "triángulos", len(p["tri"]), "mm a la piel:", m); P.guardar_pieza("sombrero_" + nombre, {"tela": p}, datos)


def gorra():
    az = rad(np.array([-180, -158, -136, -115, -95, -76, -60, -52, -44, -33, -22, -11, 0, 11, 22, 33, 44, 52, 60, 76, 95, 115, 136, 158, 180.])); k = np.array([-.0, .05, .16, .30, .45, .60, .74, .87, .95, 1.])
    A, B = np.meshgrid(az, k, indexing="ij"); d = direcciones(A, B); r = rayo(d, .0075); f = suave(rad(66), rad(38), np.abs(A))
    r = r + f * .024 * np.sin(np.clip(B / .95, 0, 1) * np.pi) ** .8 * suave(0, .35, B) + .006 * np.sin(np.clip(B, 0, 1) * np.pi) * (1 - f)
    # abolladuras: el lado izquierdo del frente se hundió
    r -= .007 * np.exp(-((A + .45) / .22) ** 2 - ((B - .62) / .16) ** 2) + .004 * np.exp(-((A - 2.2) / .5) ** 2 - ((B - .5) / .2) ** 2)
    X = MEDIO + d * r[..., None]; u = np.interp(np.degrees(A), [-180, -55, 55, 180], [0, .25, .75, 1]); U = np.stack([u, mezcla(.60, .005, B)], -1)
    dentro = X[:, :1] + (MEDIO - X[:, :1]) * [.075, 0, .075] + [0, .004, 0]; X = np.concatenate([dentro, X], 1); U = np.concatenate([np.stack([U[:, :1, 0], np.full((len(az), 1), .605)], -1), U], 1)
    partes = [Te.malla(X, U, True, False, MEDIO + [0, .02, 0])]
    # visera: sale del borde de adelante, curva
    s = np.linspace(-1, 1, 19); a = rad(64) * s; b0 = direcciones(a, np.zeros(19)); base = MEDIO + b0 * (rayo(b0, .0070))[:, None]; largo = .069 * np.clip(np.cos(s * np.pi / 2), 0, 1) ** .55; t = np.linspace(0, 1, 6)
    def pt(q, y): x = base[:, 0] * (1 + .05 * q); return np.stack([x, base[:, 1] - .10 * q * largo - .017 * q * (x / .07) ** 2 * suave(0, .5, largo / .07) + y - .010 * np.abs(s) ** 3 * q + .0015 * q * np.sin(s * 5 + 1), base[:, 2] - q * largo], -1)
    sup = np.stack([pt(q, .0016) for q in t], 1); inf = np.stack([pt(q, -.0016) for q in t], 1); uu = np.broadcast_to(((s + 1) / 2)[:, None], (19, 6)); vv = np.broadcast_to(t, (19, 6))
    m = sup.mean((0, 1)); partes += [Te.malla(sup, np.stack([.01 + uu * .48, .985 - vv * .33], -1), ref=m - [0, 1, 0]), Te.malla(inf, np.stack([.51 + uu * .48, .985 - vv * .33], -1), ref=m + [0, 1, 0])]
    canto = np.stack([sup[:, -1], (sup[:, -1] + inf[:, -1]) / 2 + [0, 0, -.0012], inf[:, -1]], 1); partes.append(Te.malla(canto, np.stack([.01 + uu[:, :3] * .48, np.full((19, 3), .662)], -1), ref=np.array([0, m[1], -.10])))
    # botón
    top = X[:, -1].mean(0); th = np.linspace(0, 2 * np.pi, 11); G = np.stack([top + np.stack([np.cos(th) * .0068 * q, np.full(11, h), np.sin(th) * .0068 * q], -1) for q, h in ((1, -.002), (1, .0015), (.65, .0036), (0, .0044))]); partes.append(Te.malla(G, np.stack(np.broadcast_arrays(.5 + .02 * np.cos(th)[None], np.array([.02, .02, .03, .03])[:, None]), -1), False, True))
    cerrar("gorra", partes, {"colores": ["#b9ad92", "#27384f", "#8d3b2a"], "pelo": "aplastado"})


def textura_gorra():
    y, x = np.mgrid[0:T, 0:T] / T; g = np.random.default_rng(3); mu = Te.ruido(3, 10, 35, 60); fino = Te.ruido(5, 1.0); c = .90 + .10 * fino - .16 * mu; alt = fino * .9; Z = np.zeros((T, T, 3)); rug = np.full((T, T), .92)
    copa = y < .61; frente = copa & (x > .25) & (x < .75); red = copa & ~frente; Z[..., 1] = 0
    # red plástica: agujeritos
    px, py = x * T, y * T; hx = np.abs(((px + (np.floor(py / 4) % 2) * 3) % 6) - 3) / 3; hy = np.abs((py % 4) - 2) / 2; hoyo = np.clip(1.25 - hx - hy * .6, 0, 1); hoyo = suave(.45, .8, hoyo); c = np.where(red, (1 - .72 * hoyo) * c, c); alt = np.where(red, -2.2 * hoyo, alt); Z[..., 0] = np.where(red, 1, Z[..., 0]); rug = np.where(red, .6, rug)
    # costuras de los gajos y del frente, banda del borde, correa de atrás
    def costura(d, ancho=1.6): return np.exp(-(d / ancho) ** 2)
    def pespunte(d, a, paso=9): return np.exp(-(d / 1.0) ** 2) * ((a % paso) < paso * .62)
    for u in (.25, .75, .5, .085, .915):
        dd = (x - u) * T; k = costura(dd) * copa; c = c * (1 - .45 * k); alt = alt - 2.6 * k
        for o in (-5, 5): k = pespunte(dd - o, py) * copa; c = c * (1 + .14 * k) ; alt = alt + .9 * k
    b = copa & (y > .555); c = np.where(b, .90 + .08 * fino - .20 * mu, c); alt = np.where(b, fino * .9 + 1.0, alt); Z[..., 0] = np.where(b, 1, Z[..., 0]); rug = np.where(b, .92, rug); k = costura((y - .555) * T, 1.3) * copa; c = c * (1 - .4 * k); alt -= 2 * k; k = pespunte((y - .568) * T, px) * copa; c = c * (1 + .2 * k); alt += .8 * k
    for lado in (x < .06, x > .94): q = lado & (y > .50) & (y < .54); c = np.where(q, .55 + .2 * ((px % 10) < 5), c); alt = np.where(q, 2.5, alt); rug = np.where(q, .45, rug)
    # visera: arriba y abajo, pespuntes en curva y canto gastado
    vi = y > .64; q = (.985 - y) / .33; ab = x > .5; Z[..., 0] = np.where(vi, 1, Z[..., 0]); s = np.where(ab, (x - .75) / .24, (x - .25) / .24)
    for o in (.12, .28, .44, .60, .76): k = pespunte((q - o) * .33 * T, px, 8) * vi; c = c * (1 - .10 * k); alt += .8 * k - 1.2 * costura((q - o) * .33 * T, 2.4) * vi
    gasto = vi * (suave(.90, 1.0, q + (mu - .5) * .12) + suave(.92, 1., np.abs(s)) * .4); c = np.where(vi, c * (.95 - .25 * ab), c); C = np.dstack([c] * 3); g_ = np.clip(gasto, 0, 1)[..., None]; C = C * (1 - g_) + np.array([.66, .60, .50]) * (.8 + .2 * fino[..., None]) * g_; Z[..., 2] = np.maximum(Z[..., 2], g_[..., 0])
    # sudor: marea en la banda y en el frente
    ma = np.exp(-(((y - .50 + (mu - .5) * .10)) / .012) ** 2) * frente * .22 + suave(.47, .56, y + (mu - .5) * .1) * frente * .16; C = C * (1 - ma[..., None] * [.7, 1., 1.5])
    # parche del club de pesca: un pez dibujado, sin letras
    S = 4; im = Image.new("RGB", (150 * S, 96 * S), (0, 0, 0)); ms = Image.new("L", im.size, 0); dr = ImageDraw.Draw(im); dm = ImageDraw.Draw(ms); W, H_ = im.size
    dm.rounded_rectangle([2, 2, W - 3, H_ - 3], 26 * S, fill=255); dr.rectangle([0, 0, W, H_], fill=(222, 208, 170)); dr.rounded_rectangle([4 * S, 4 * S, W - 4 * S, H_ - 4 * S], 23 * S, outline=(140, 52, 34), width=5 * S)
    dr.rectangle([12 * S, 62 * S, W - 12 * S, 80 * S], fill=(66, 110, 128))
    for i in range(6): dr.arc([(12 + i * 21) * S, 56 * S, (33 + i * 21) * S, 70 * S], 180, 360, fill=(222, 208, 170), width=2 * S)
    dr.polygon([(105 * S, 44 * S), (130 * S, 26 * S), (124 * S, 45 * S), (130 * S, 62 * S)], fill=(150, 84, 38)); dr.ellipse([26 * S, 22 * S, 112 * S, 64 * S], fill=(186, 118, 52), outline=(70, 40, 24), width=2 * S); dr.polygon([(56 * S, 24 * S), (78 * S, 10 * S), (92 * S, 25 * S)], fill=(150, 84, 38)); dr.chord([28 * S, 38 * S, 104 * S, 64 * S], 10, 170, fill=(228, 196, 130)); dr.ellipse([36 * S, 34 * S, 46 * S, 44 * S], fill=(240, 235, 220)); dr.ellipse([39 * S, 37 * S, 44 * S, 42 * S], fill=(30, 22, 20)); dr.line([(27 * S, 48 * S), (42 * S, 51 * S)], fill=(70, 40, 24), width=2 * S)
    for i in range(3): dr.arc([(52 + i * 14) * S, 32 * S, (66 + i * 14) * S, 54 * S], 270, 90, fill=(120, 68, 32), width=2 * S)
    # Pillow gira al pegar: la cabeza mira a -Z, así que +X queda a la izquierda de quien mira
    w, h = 118, 92; im = im.resize((w, h), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT); ms = ms.resize((w, h), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT); x0, y0 = 256 - w // 2, 172; pa = np.asarray(im) / 255.; mk = np.asarray(ms) / 255.; q = (slice(y0, y0 + h), slice(x0, x0 + w)); gas = suave(.60, .80, mu[q] * .7 + fino[q] * .3)[..., None] * .6; pa = (pa * (1 - gas) + np.array([.80, .75, .64]) * gas) * (.86 + .14 * np.sin(np.arange(w) * 1.6) ** 2)[None, :, None]
    C[q] = C[q] * (1 - mk[..., None]) + pa * mk[..., None]; Z[q] = Z[q] * (1 - mk[..., None]); Z[q][..., 2] = np.maximum(Z[q][..., 2], mk); alt[q] = alt[q] * (1 - mk) + mk * 3
    Te.guardar("sombrero_gorra", C, gaussian_filter(alt, .5), rug=rug, zonas=Z)


def gorro():
    nA = 41; az = np.linspace(-np.pi, np.pi, nA); k = np.array([.0, .10, .21, .22, .30, .42, .55, .68, .80, .90, .97, 1.]); A, B = np.meshgrid(az, k, indexing="ij"); d = direcciones(A, B); r = rayo(d, .0070)
    g = np.random.default_rng(4); on = .0025 * np.sin(A * 3 + 1) * np.sin(B * 5) + .0022 * np.sin(A * 7 + B * 9); alto = suave(.35, 1, B); r = r + .003 + on * suave(.2, .4, B) + .020 * alto
    X = MEDIO + d * r[..., None]; X = X + np.stack([.006 * alto, -.004 * alto * 0, .020 * alto ** 1.5], -1); X[..., 1] -= .012 * alto ** 2 * suave(-.09, .02, X[..., 2])   # la punta sobra y cae para atrás
    # doblez: una banda gruesa por encima
    kb = np.array([-.035, -.045, -.03, .06, .16, .215, .235, .215]); eb = np.array([.004, .0075, .0115, .0135, .0132, .0125, .0095, .0060]); Ab, Bb = np.meshgrid(az, kb, indexing="ij"); irreg = 1 + .10 * np.sin(Ab * 2 + .6) + .05 * np.sin(Ab * 5); db = direcciones(Ab, np.where(Bb > .1, Bb * irreg, Bb)); rb = rayo(db, .0) + eb + .0008 * np.sin(Ab * 9); Xb = MEDIO + db * rb[..., None]
    u = (az + np.pi) / (2 * np.pi); U = np.stack(np.broadcast_arrays(u[:, None], mezcla(.66, .01, k)[None]), -1); Ub = np.stack(np.broadcast_arrays(u[:, None], np.array([.985, .97, .955, .86, .76, .705, .685, .675])[None]), -1)
    cerrar("gorro", [Te.malla(X, U, True, False, MEDIO + [0, .03, 0]), Te.malla(Xb, Ub, True, False, MEDIO)], {"colores": ["#5b6b4a", "#5b6b4a"], "pelo": "aplastado"})


def textura_gorro():
    y, x = np.mgrid[0:T, 0:T]; mu = Te.ruido(9, 12, 40); fino = Te.ruido(2, .8); n = 44; f = x * n / T; c = f % 1; canal = np.abs(c - .5) * 2   # cada canalón: una columna de puntos en V
    paso = 9.; v = ((y + np.abs(c - .5) * 11) % paso) / paso; punto = np.sin(v * np.pi) ** .7; rib = np.clip(1 - canal ** 2.2, 0, 1); h = rib * (2.2 + 1.3 * punto); tono = .42 + .42 * rib * (.55 + .45 * punto) + .12 * fino; tono = tono * (1.06 - .22 * mu)
    borde = np.exp(-((y - .672 * T) / 4) ** 2); tono = tono * (1 - .4 * borde); pel = np.random.default_rng(1).random((T, T)) > .9985; pel = gaussian_filter(pel.astype(float), 1.1) * 7; tono = np.clip(tono + pel * .25, 0, 1); h = h + pel * 1.5   # pelusas
    Te.guardar("sombrero_gorro", tono, h, rug=.97, f=1.2)


if __name__ == "__main__":
    q = sys.argv[1:] or ["gorra", "gorro"]
    if "gorra" in q: textura_gorra(); gorra()
    if "gorro" in q: textura_gorro(); gorro()
