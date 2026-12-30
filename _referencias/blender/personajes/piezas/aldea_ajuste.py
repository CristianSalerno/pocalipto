"""Que la prenda de ARRIBA siga a las piernas igual que el pantalón: corrige los pesos de una prenda ya hecha, sin volver a coserla.
Prueba zancadas con el pantalón puesto y, donde la pierna atraviesa la tela (por delante o por detrás), esa tela sigue al muslo un poco más.
Uso: python3 aldea_ajuste.py torso_remera_flaco piernas_short_flaco [más pantalones...]      Después, empaquetar.gd con el nombre de la prenda
Con «espalda» solo toca la mitad de atrás (remeras y musculosas: por delante ya siguen bien); «espalda=2» la separa el doble.
Ojo: parte de la prenda recién cosida; correrlo dos veces sobre la misma la ajusta dos veces."""
import sys, os
import aldea_torso as A
from aldea_torso import np, P, cKDTree, suave, uni
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
import formato

PASOS = [(.35, -.3), (.7, -.4), (1., -.5), (.6, -.75), (.2, -.7)]


def pesos(q, x, n):
    W = np.zeros((n, 12)); h, w = q[x + "huesos"].reshape(n, -1), q[x + "pesos"].reshape(n, -1)
    for j in range(h.shape[1]): np.add.at(W, (np.arange(n), h[:, j]), w[:, j])
    return W


def girar(v, H, J, ang, n=None):
    r = v * (1 - H.sum(1, keepdims=True)); m = None if n is None else n * (1 - H.sum(1, keepdims=True))
    for l in (0, 1):
        co, se = np.cos(ang[l]), np.sin(ang[l]); R = np.array([[1, 0, 0], [0, co, -se], [0, se, co]]); r = r + H[:, l:l + 1] * ((v - J[l]) @ R.T + J[l])
        if n is not None: m = m + H[:, l:l + 1] * (n @ R.T)
    return r if n is None else (r, uni(m))


def ajustar(prenda, pantalones, aire=.007, tope=.02, espalda=False):
    cu = prenda.split("_")[-1]; art = P.cuerpo(cu)["art"]; a = art["Cadera"][1]; J = [np.array(art[x]) for x in ("MusloIzq", "MusloDer")]; V, N, H = [], [], []
    for p in pantalones:
        q, d = P.leer(p)
        for x in d["partes"]: v = q[x + "v"].astype(float); W = pesos(q, x, len(v)); V.append(v); N.append(q[x + "n"].astype(float)); H.append(np.stack([W[:, 8] + W[:, 9], W[:, 10] + W[:, 11]], -1))
    V, N, H = map(np.concatenate, (V, N, H)); ce = np.stack([np.where(V[:, 0] * J[0][0] > 0, J[0][0], J[1][0]), V[:, 1], np.full(len(V), J[0][2])], -1); s = V[:, 1] < a + .16; V, N, H = V[s], N[s], H[s]
    s = 1. if girar(J[0][None] - [[0, .4, 0]], np.array([[1., 0]]), J, (.5, 0))[0, 2] < J[0][2] else -1.
    pasos = []
    for x, y in PASOS:
        for z in ((x, y), (y, x)): z = (s * z[0], s * z[1]); r, m = girar(V, H, J, z, N); pasos.append((z, r, m, cKDTree(r)))
    q, d = P.leer(prenda)
    for x in d["partes"]:
        v = q[x + "v"].astype(float); W = pesos(q, x, len(v)); ab = np.flatnonzero((v[:, 1] < a + .14) & (W[:, 4:8].sum(1) < .05)); f0 = v[ab]; f = f0.copy(); W0 = W[ab]; n0 = uni((f0 - np.array([0, 0, J[0][2]])) * [1, 0, 1])
        b = suave(a + .14, a + .04, f0[:, 1]) * (suave(J[0][2] - .01, J[0][2] + .04, f0[:, 2]) if espalda else 1); de = suave(-.08, .08, f0[:, 0]); L = np.stack([1 - de, de], -1)
        if J[0][0] > 0: L = L[:, ::-1]
        _, ve = cKDTree(f0).query(f0, 24); g = np.zeros(len(f0)); u = np.zeros(len(f0)); h0 = np.stack([W0[:, 8] + W0[:, 9], W0[:, 10] + W0[:, 11]], -1); primero = None
        # solo cuenta el pantalón que está justo debajo (misma cara del cuerpo): la otra pierna no empuja
        for it in range(80):
            toca = np.zeros(len(f0), bool); hh = h0 * (1 - g[:, None]) + L * g[:, None]
            for z, r, m, ar in pasos:
                y, ny = girar(f, hh, J, z, n0); ds, i = ar.query(y, 6); k = ((y[:, None] - r[i]) * m[i]).sum(-1).mean(1); toca |= (k < aire) & (k > -.07) & (ds[:, 0] < .08) & ((m[i].mean(1) * ny).sum(-1) > .3)
            if primero is None: primero = toca.sum()
            g = np.clip(g + .04 * toca * b, 0, 1); g = np.minimum(.5 * g + .5 * g[ve].mean(1), b)
            if it > 35: u = np.clip(u + .0012 * toca, 0, tope)[ve].mean(1); f = f0 + n0 * (u * b)[:, None]
        if espalda: u = u[ve].max(1)[ve].mean(1); f = f0 + n0 * (u * b)[:, None]  # pareja: sin pozos entre un punto separado y el de al lado
        print(prenda, x, "tocaban", int(primero), "quedan", int(toca.sum()), "de", len(ab), "| sigue hasta %.2f, se separa hasta %.0f mm" % (g.max(), u.max() * 1000))
        W2 = W0 * (1 - g[:, None]); W2[:, [8, 10]] += L * g[:, None]; W[ab] = W2; v[ab] = f; h, w = P.cuatro(W); q[x + "v"] = v.astype(np.float32); q[x + "huesos"] = np.asarray(h).reshape(q[x + "huesos"].shape); q[x + "pesos"] = np.asarray(w).reshape(q[x + "pesos"].shape)
    formato.guardar(prenda, "prenda", q, d)


if __name__ == "__main__": 
    e = [x for x in sys.argv if x.startswith("espalda")]; m = float((e[0].split("=") + ["1"])[1]) if e else 1.
    ajustar(sys.argv[1], [x for x in sys.argv[2:] if x not in e], aire=.007 * m, tope=.02 * m, espalda=bool(e))
