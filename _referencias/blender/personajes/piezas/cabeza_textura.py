"""Textura gris compartida por pelos, cejas y barbas: "mechones" (1024). Arriba (v 0..0,5): pelo peinado parejo que da la
vuelta en u, para los casquetes. Abajo (v 0,5..1): 8 mechones con puntas deshilachadas. Y "rapado" (512): pelito corto."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K


def hebras(an, al, lista, envuelve=False):
    """lista: (x0, x1, v0, v1, ancho, tono, onda, fase, z) en px. Devuelve tono, altura y tapado."""
    C = np.full((al, an), .16); Z = np.full((al, an), -9.); A = np.zeros((al, an)); y = np.arange(al)
    for x0, x1, v0, v1, w, tono, onda, fase, z in lista:
        r = y[(y >= v0) & (y < v1)]; t = (r - v0) / max(v1 - v0, 1); cx = K.mezcla(x0, x1, t ** 1.6) + onda * np.sin(t * 5 + fase); ww = np.maximum(w * (1 - np.clip((t - .55) / .45, 0, 1) ** 1.5 * .85), .6)
        ww = np.maximum(ww * np.minimum(1, .15 + t * (6 if envuelve else 9)), .5)
        m = int(np.ceil(w)) + 1; o = np.arange(-m, m + 1); X = np.round(cx)[:, None].astype(int) + o; e = (X - cx[:, None]) / ww[:, None]; h = 1 - e * e; ok = h > 0; R = np.broadcast_to(r[:, None], X.shape)
        if envuelve: X = X % an
        else: ok &= (X >= 0) & (X < an)
        zz = z + h * .35; ok[ok] = zz[ok] > Z[R[ok], X[ok]]; a, b = R[ok], X[ok]; Z[a, b] = zz[ok]
        luz = np.where(h > .0, .30 + .70 * np.clip(h, 0, 1) ** .7, 0) * (1 + .12 * e); C[a, b] = (tono * luz)[ok]; A[a, b] = 1
    return C, Z, A


def normal(alt, f):
    gy, gx = np.gradient(gaussian_filter(alt, .7, mode=["nearest", "wrap"])); n = np.stack([-gx * f, gy * f, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * .5 + .5


def guardar(nombre, c, a, n):
    os.makedirs(K.TMP + "/tex", exist_ok=True)
    Image.fromarray((np.dstack([np.clip(c, 0, 1)] * 3 + [np.clip(a, 0, 1)]) * 255).astype(np.uint8), "RGBA").save(f"{K.TMP}/tex/{nombre}_color.png")
    Image.fromarray((np.clip(n, 0, 1) * 255).astype(np.uint8)).save(f"{K.TMP}/tex/{nombre}_normal.png")


def mechones():
    g = np.random.default_rng(11); W = 1024; H = 512
    L = []
    for i in range(5200):
        x = g.random() * W; v0 = g.uniform(-160, 480); L.append((x, x + g.normal(0, 14), v0, v0 + g.uniform(120, 330), g.uniform(1.0, 2.6), g.uniform(.45, 1.0), g.uniform(0, 5), g.random() * 6, g.random() * 3))
    c, z, a = hebras(W, H, L, True); z = z + g.random(z.shape) * .01; alfa = np.where(a > 0, .5 + .5 * np.clip((z - z.min()) / (3.35 - z.min()), 0, 1), .5); alfa = .5 + .5 * np.argsort(np.argsort(gaussian_filter(np.maximum(z, -.5), .5, mode='wrap').ravel())).reshape(alfa.shape) / alfa.size
    cc = [c]; aa = [np.clip(alfa, .5, 1)]; zz = [z]
    fila_c, fila_a, fila_z = [], [], []
    for k in range(8):
        w = 128; L = []; n = [30, 26, 34, 24, 30, 28, 22, 32][k]; junta = [.35, .5, .25, .6, .4, .3, .7, .45][k]; desvio = g.uniform(-14, 14)
        for i in range(n * 2):
            fondo = i < n; x0 = g.uniform(-4, w + 4) if i >= 14 else i * (w + 8) / 13 - 4; fin = g.uniform(.60, 1.0) if abs(x0 / w - .5) > .3 else g.uniform(.8, 1.0)
            L.append((x0, w / 2 + desvio + (x0 - w / 2) * junta, H * g.uniform(.0, .16 if fondo else .34), H * min(fin, .985), g.uniform(4.5, 8.5) if fondo else g.uniform(2., 5), g.uniform(.4, .75) if fondo else g.uniform(.5, 1.), g.uniform(0, 5), g.random() * 6, (0 if fondo else 1) + g.random() * 1.6))
        c, z, a = hebras(w, H, L); luz = np.linspace(0, 1, H)[:, None]; c = c * (.86 + .24 * np.exp(-((luz - .42) / .16) ** 2)); fila_c.append(c); rango = np.argsort(np.argsort((gaussian_filter(z, .6) + (a < .5) * -20).ravel())).reshape(a.shape); piso = (a < .5).sum(); fila_a.append(gaussian_filter(a, .5) * (.56 + .44 * np.clip((rango - piso) / max(a.size - piso, 1), 0, 1))); fila_z.append(np.where(a > 0, z, -1))
    cc.append(np.hstack(fila_c)); aa.append(np.hstack(fila_a)); zz.append(np.hstack(fila_z)); z = np.clip(np.vstack(zz), -1, 4)
    guardar("mechones", np.vstack(cc), np.vstack(aa), normal(z, 1.5))


def rapado():
    """pelito corto peinado hacia abajo (+v); se repite para los dos lados"""
    g = np.random.default_rng(5); T = 512; C = np.full((T, T), .5); Z = np.zeros((T, T)); s = np.linspace(0, 1, 40)
    for i in range(5200):
        x, y = g.random(2) * T; b = g.normal(0, .38); l = g.uniform(16, 38); tono = g.uniform(.45, 1); z = g.random(); w = g.uniform(1.0, 2.0)
        for o in (-1, 0, 1):
            X = np.round(x + np.sin(b) * l * s + o * w * .5).astype(int) % T; Y = np.round(y + np.cos(b) * l * s).astype(int) % T; m = Z[Y, X] < z; C[Y[m], X[m]] = tono * (1 - .25 * abs(o)); Z[Y[m], X[m]] = z
    al = .5 + .5 * np.argsort(np.argsort((gaussian_filter(Z, .7, mode="wrap") + g.random(Z.shape) * .001).ravel())).reshape(Z.shape) / Z.size; guardar("rapado", gaussian_filter(C, .5, mode="wrap"), al, normal(Z * 2, 1.0))


if __name__ == "__main__": mechones(); rapado(); print("texturas en", K.TMP + "/tex")
