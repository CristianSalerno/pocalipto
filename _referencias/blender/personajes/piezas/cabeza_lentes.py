"""Lentes: redondos (alambre fino, torcidos) y cuadrados (acetato grueso con cinta en el puente).
Van rectos: el frente sigue al puente de la nariz y se ensancha parejo con las sienes; cada patilla va de la bisagra a su oreja.
   python3 cabeza_lentes.py"""
import os, sys
import numpy as np
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K, cabeza_tela as Te
from cabeza_comun import P, suave, mezcla, uni
D = K.dist()

PUENTE = [K.cerca_de(p) for p in [(.007, 1.640, -.19), (-.007, 1.640, -.19)]]
SIEN = {s: [K.cerca_de((s * .078, y, -.112)) for y in (1.640, 1.656)] for s in (1, -1)}
OREJA = {s: [K.cerca_de((s * .088, 1.664, z)) for z in (-.072, -.056)] for s in (1, -1)}
XT = float(np.abs(K.H["v"][SIEN[1] + SIEN[-1]][:, 0]).mean()); IDS = PUENTE + SIEN[1] + SIEN[-1] + OREJA[1] + OREJA[-1]


def anclar(p, u=0.):
    """u: 0 = sigue al frente, 1 = sigue a la oreja de su lado"""
    v = p["v"]; M = len(v); u = np.broadcast_to(u, (M,)); s = v[:, 0] / XT; W = np.zeros((M, 10)); der = v[:, 0] > 0; f = 1 - u
    W[:, 0:2] = (f / 2)[:, None]; W[:, 2:4] = (f * s / 4)[:, None]; W[:, 4:6] = (-f * s / 4)[:, None]; W[:, 6:8] = (u * der / 2)[:, None]; W[:, 8:10] = (u * ~der / 2)[:, None]
    p["ancla"] = np.tile(IDS, (M, 1)); p["ancla_peso"] = W; return p


def aro(ancho, alto, r, M, caida=0.):
    """rectángulo redondeado (r = esquina) o círculo; caida: el lado de afuera más bajo o el de adentro cortado"""
    a = np.linspace(0, 2 * np.pi, M + 1); c, s = np.cos(a), np.sin(a); e = r; x = np.sign(c) * np.abs(c) ** e * ancho; y = np.sign(s) * np.abs(s) ** e * alto
    return x, y * (1 - caida * (x < 0) * (-x / ancho) * (y < 0))


def frente_z(x, z0, curva): return z0 + curva * (np.abs(x) / .06) ** 2


def lentes(nombre, cx, cy, ancho, alto, r, z0, curva, incl, perfil, M, brazo, caida, colores, puente_y):
    R = []; V = []
    def P3(x, y): return np.stack([x, y, frente_z(x, z0, curva) + (y - cy) * incl], -1)
    for s in (1, -1):
        x, y = aro(ancho, alto, r, M, caida); C = P3(s * (cx + x), cy + y); N = np.tile([0, 0, -1.], (len(C), 1)); R.append(anclar(Te.barrido(C, N, perfil, (0, 0), (.5, .5), True)))
        k = np.array([1., .66, .33, .0]); X = np.stack([P3(s * (cx + x * q), cy + y * q) - [0, 0, .0022 * (1 - q * q)] for q in k]); X[..., 2] += .0004; g = Te.malla(X, np.zeros(X.shape[:2] + (2,)), False, True, X.mean((0, 1)) + [0, 0, 1.]); V.append(anclar(g))
    # puente
    hx = cx - ancho + .0006; t = np.linspace(-1, 1, 9); C = P3(t * hx, puente_y + .0030 * (1 - t * t)); C[:, 2] -= .0018 * (1 - t * t); R.append(anclar(Te.barrido(C, np.tile([0, 0, -1.], (9, 1)), perfil * ([.95, 1.0] if nombre == "cuadrados" else [1, 1]), (0, 0), (.5, .5))))
    if nombre == "cuadrados":   # la cinta blanca de siempre
        t = np.linspace(-1, 1, 7); C = P3(t * .0062, puente_y + .0030 * (1 - (t * .0062 / hx) ** 2)); C[:, 2] -= .0018; R.append(anclar(Te.barrido(C, np.tile([0, 0, -1.], (7, 1)), perfil * [1.32, 1.4], (.52, .02), (.98, .48), ancho=1 + .10 * np.sin(t * 9), alto=1 + .06 * np.cos(t * 7))))
    # patillas
    a, b = brazo
    for s in (1, -1):
        xb = s * (cx + ancho + (.0012 if nombre == "cuadrados" else .0008)); yb = cy + alto * .52; zb = frente_z(xb, z0, curva)
        ore = np.array([s * .0865, 1.6655, -.066]); ini = np.array([xb, yb, zb + .001]); cod = np.array([s * (abs(xb) + .0025), yb, zb + .008])
        cam = [ini, cod] + [mezcla(cod, ore, q) + [s * .0030 * np.sin(q * np.pi), .0, 0] for q in (.25, .5, .75, 1.)] + [ore + [s * -.0012, -.0045, .0085], ore + [s * -.0045, -.014, .0140], ore + [s * -.0085, -.025, .0165]]
        C = np.array(cam); u = np.array([0, 0, .25, .5, .75, 1, 1, 1, 1.]); d = D(C); m = np.maximum(d, .0022 + a); C[2:] += (D.normal(C) * (m - d)[:, None] * [1, 0, .3])[2:]
        N = np.tile([s * 1., 0, 0], (len(C), 1)); N[0] = [0, 0, -1]; N[1] = uni(np.array([s * 1., 0, -1])); pf = Te.biselado(b, a, min(a, b) * .5); q = Te.barrido(C, N, pf, (0, .52), (.98, .98), ancho=np.interp(np.arange(9), [0, 2, 5, 8], [1.25, 1.1, .8, 1.15 if nombre == "cuadrados" else 1.5])); R.append(anclar(q, np.repeat(u, 9)))
        for k, h in ((0, [0, 0, -1.]), (-1, [0, -1., .3])): X = q["v"].reshape(9, 9, 3)[k, :8]; R.append(anclar(Te.tapa(X, np.full((8, 2), .1), h), u[k]))
        if nombre == "redondos":   # plaquetas de la nariz
            c0 = np.array([s * .0098, 1.6335, z0 + .0095]); th = np.linspace(0, 2 * np.pi, 9); X = np.stack([c0 + np.stack([np.sin(th) * .0012 * q * s * -1, np.cos(th) * .0048 * q, np.sin(th) * .0030 * q], -1) + [s * .0012 * (1 - q), 0, 0] for q in (1, .6, 0.)]); g = Te.malla(X, np.full(X.shape[:2] + (2,), .25), False, True); R.append(anclar(g))
            C = np.array([[s * (cx - ancho), 1.638, z0], [s * (cx - ancho - .001), 1.640, z0 + .005], c0]); R.append(anclar(Te.barrido(C, np.tile([0, 1., 0], (3, 1)), Te.biselado(.0005, .0005, .0002), (0, 0), (.2, .2))))
    arm = K.juntar(*R); vid = K.juntar(*V); m = [f"{cu} {1000 * D2(K.acomodar(arm, cu, ca)).min():.1f}/{1000 * D2(K.acomodar(vid, cu, ca)).min():.1f}" for cu, ca in K.PARES for D2 in [K.dist(cu, ca)]]
    print(nombre, len(arm["tri"]), "+", len(vid["tri"]), "mm a la piel (armazón/vidrio):", m); P.guardar_pieza("lentes_" + nombre, {"armazon": arm, "vidrio": vid}, {"colores": colores, "vidrio": ["vidrio"]})


def texturas():
    T = 512; g = np.random.default_rng(2); ra = np.zeros((T, T))
    for i in range(240):
        x, y = g.random(2) * T; a = g.uniform(-.4, .4); l = g.uniform(10, 70); s = np.linspace(0, l, int(l * 2)); X = (x + np.cos(a) * s).astype(int) % T; Y = (y + np.sin(a) * s).astype(int) % T; ra[Y, X] = np.maximum(ra[Y, X], g.uniform(.2, 1))
    ra = gaussian_filter(ra, .6); mu = Te.ruido(4, 14, 40); cinta = np.zeros((T, T)); cinta[:262, 262:] = 1; pl = np.sin(np.arange(T) / 13. + 3 * Te.ruido(8, 30)); pliegue = np.clip(np.abs(pl), 0, 1) ** .3
    c = .92 + ra * .10 - .12 * mu; cc = np.dstack([c] * 3); tela = np.dstack([.80 - .22 * mu, .77 - .24 * mu, .68 - .28 * mu]) * (.72 + .28 * pliegue)[..., None]; cc = np.where(cinta[..., None] > 0, tela, cc); z = np.zeros((T, T, 3)); z[..., 2] = cinta
    alt = np.where(cinta > 0, pliegue * 2.5, ra * -.6); Te.guardar("lentes_cuadrados", cc, alt, rug=np.where(cinta > 0, .85, .26 + .3 * mu + .3 * ra), zonas=z)
    ox = suave(.62, .85, mu); Te.guardar("lentes_redondos", np.dstack([.95 - .3 * ox, .95 - .45 * ox, .95 - .55 * ox]) * (1 - .2 * ra)[..., None], ra * -.5, rug=.32 + .4 * ox, metal=.85 - .5 * ox)


if __name__ == "__main__":
    texturas()
    lentes("cuadrados", .0335, 1.6400, .0268, .0195, .42, -.2015, .009, -.10, Te.biselado(.0025, .0021, .0008), 28, (.0019, .0042), .16, ["#1b1817"], 1.6475)
    lentes("redondos", .0325, 1.6385, .0225, .0225, 1., -.2000, .008, -.10, Te.biselado(.0009, .0009, .0004), 28, (.0008, .0011), 0., ["#a08a5c"], 1.6455)
