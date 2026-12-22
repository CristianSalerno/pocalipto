"""Pinta las texturas de toda la ropa (PNG).  ROPA_PNG=<carpeta> python3 ropa_pintura.py [prendas...]
Después: tools/personajes/texturas.gd -- <carpeta> torso_ piernas_"""
from ropa_textura import *
import ropa_torso as T
import ropa_piernas as L

FB, CB, AB, FM = T.FB, T.CB, T.AB, T.FM


def px(uv): return np.asarray(uv, float) * 1024


def base_torso(l, tipo, mangas=True, hilo=(.97, .95, .9)):
    U = {k: px(v) for k, v in T.uv_torso(tipo).items() if isinstance(v, np.ndarray)}
    l.usar(.42); l.arrugar(1.3, (90, 24), 1.3, 1, suave(.4, .75, ruido(l.S, 160, l.sem + 77, 3)))
    for q in ("frente", "espalda"):
        u = U[q]; me = u[:, (CB - 1) // 2]; al = u[-1, 0, 1] - u[0, 0, 1]; an = abs(u[-1, -1, 0] - u[-1, 0, 0]); l.costura([u[AB - 1:, 0], u[AB - 1:, -1]], .9)
        l.costura([u[:AB, 0], u[:AB, -1]], 1.3); l.costura([u[0, :9], u[0, -9:]], 1.1)
        for c in (0, -1): l.transpirar(*u[AB + 1, c], an * .17, al * .15, .75)
        if q == "frente": l.transpirar(me[6, 0], me[8, 1] + 20, an * .15, al * .16, .42)
        else: l.transpirar(me[6, 0], me[14, 1], an * .13, al * .30, .55)
        l.multiplicar(.35 * np.exp(-l.lejos(u[-1]) / 26.), (.72, .66, .57))
        if tipo != "camisa": l.dobladillo(u[-1], (0, -1), 14, zona=None)
    f = U["frente"]; r = f[AB:-8, 12:-12].reshape(-1, 2); l.manchas(*((5, 17, .5) if tipo == 'remera' else (2, 14, .4)), (.62, .47, .30), 11, r); l.manchas(3, 30, .28 if tipo == 'remera' else .15, (.75, .68, .5), 23, r); l.salpicar(16, 5, fuerza=.45)
    if mangas:
        for q in ("mangaDer", "mangaIzq"):
            u = U[q]; l.costura([u[0]], 1.3); l.costura([u[:, 0], u[:, -1]], .9)
            for c in (0, -1): l.transpirar(*u[1, c], 70, 48, .7)
    return U


def remera():
    l = Lienzo(1024, 3); l.punto(1.); U = base_torso(l, "remera")
    for q in ("mangaDer", "mangaIzq"): l.dobladillo(U[q][-1], (0, -1), 11)
    cuello(l, (8, 984, 590, 30)); m = l.caja(612, 980, 404, 44, .6); l.color[m > .5] = np.array([.93, .92, .90]); l.puntadas([(612, 990), (1012, 990)]); l.puntadas([(612, 1013), (1012, 1013)]); l.guardar("torso_remera")


def cuello(l, c, canale=True):
    x, y, w, h = c; m = l.caja(x - 6, y - 3, w + 12, h + 6, .5); l.color = l.color * (1 - m[..., None]) + .92 * m[..., None]; l.alto *= 1 - m; l.zona(m, 0); r = ruido(l.S, 60, l.sem + 90, 4)
    if canale: s_ = np.sin(l.x * 2 * np.pi / 6.); l.alto += m * 1.1 * s_; l.multiplicar(m * .22 * (s_ < -.2), (.5, .5, .5))
    l.multiplicar(m * .45 * suave(.45, .8, r), (.72, .66, .55)); l.multiplicar(m * .5 * np.exp(-np.abs(l.y - (y + 3)) / 3.), (.5, .47, .44)); l.multiplicar(m * .3 * np.exp(-np.abs(l.y - (y + h * .9)) / 3.), (1.0, .9, .8))


def musculosa():
    l = Lienzo(1024, 8); l.punto(1.); s_ = np.sin(l.x * 2 * np.pi / 7.); l.alto += .55 * s_; l.multiplicar(.10 * (s_ < -.3), (.6, .6, .6)); U = base_torso(l, "musculosa", False); f, e = U["frente"], U["espalda"]
    l.manchas(3, 60, .30, (.80, .72, .5), 31, f[10:, 10:-10].reshape(-1, 2)); l.manchas(2, 24, .4, (.55, .38, .22), 37, f[AB:-20, 16:-16].reshape(-1, 2))
    r = np.random.RandomState(5)                                                       # agujeritos zurcidos y corridas
    for u in (f, e):
        for _ in range(2): c = u[r.randint(AB, FB - 6), r.randint(8, CB - 8)]; d = np.hypot((l.x - c[0]) * 1.3, l.y - c[1]) / r.uniform(3, 6); l.multiplicar(suave(1.1, .7, d) * .75, (.35, .3, .27)); l.alto -= 1.5 * suave(1.2, .6, d); l.alto += 1.2 * np.exp(-((d - 1.4) / .35) ** 2)
    cuello(l, (8, 984, 590, 30), False); cuello(l, (8, 940, 590, 30), False)
    for y in (990, 1008, 946, 964): l.puntadas([(8, y), (598, y)], 4, 2.2, 1., (.95, .93, .88))
    l.guardar("torso_musculosa")


def hoja_palma(l, x, y, largo, giro):
    """Hoja de palmera: un nervio curvo y dedos a los dos lados."""
    m = np.zeros((l.S, l.S)); a = np.linspace(0, 1, 11); gx = giro + .7 * (a - .5); cx = x + np.r_[0, np.cumsum(np.cos(gx[1:]))] * largo / 10; cy = y + np.r_[0, np.cumsum(np.sin(gx[1:]))] * largo / 10
    for i in range(1, 11):
        for s_ in (-1, 1):
            g = gx[i] + s_ * (1.05 - .5 * a[i]); L_ = largo * (.42 - .26 * abs(a[i] - .35)); dx, dy = l.x - cx[i], l.y - cy[i]; u = dx * np.cos(g) + dy * np.sin(g); v = -dx * np.sin(g) + dy * np.cos(g); k = np.clip(u / L_, 0, 1); an = largo * .042 * np.sqrt(np.clip(k * (1 - k) * 4, 0, 1)) + .01; m = np.maximum(m, suave(an + .7, an - .7, np.abs(v)) * (u > 0) * (u < L_))
    return np.maximum(m, suave(2.2, 1., l.lejos(np.c_[cx, cy])))


def flor(l, x, y, r, giro):
    """Flor de cinco pétalos: (pétalos, centro)."""
    dx, dy = l.x - x, l.y - y; d = np.hypot(dx, dy); a = np.arctan2(dy, dx) + giro; b = r * (.62 + .38 * np.abs(np.cos(a * 2.5)) ** .7); return suave(b + .8, b - .8, d) * (1 - .55 * suave(.10, .03, np.abs(np.sin(a * 2.5))) * (d > r * .25)), suave(r * .30 + .8, r * .30 - .8, d)


def camisa():
    import ropa_camisa as K
    l = Lienzo(1024, 21); l.sarga(.35, 3.); r = np.random.RandomState(12); pu = []
    for _ in range(4000):                                                                 # dibujo propio: palmas y flores, sin amontonarse
        q = r.uniform(0, 1024, 2); 
        if all(np.hypot(*(q - z)) > 66 for z in pu): pu.append(q)
    ho, fl, ce = (np.zeros((1024, 1024)) for _ in range(3))
    for i, (x, y) in enumerate(pu):
        g = r.uniform(0, 6.28)
        if i % 5 < 3: L_ = r.uniform(72, 92); ho = np.maximum(ho, hoja_palma(l, x - np.cos(g) * L_ / 2, y - np.sin(g) * L_ / 2, L_, g))
        else: a, b = flor(l, x, y, r.uniform(22, 29), g); fl = np.maximum(fl, a); ce = np.maximum(ce, b)
    gas = .82 + .18 * suave(.3, .6, ruido(1024, 9, 77, 3)); l.zona(ho * gas, 0); l.zona(fl * gas, 1); l.multiplicar(ce * .85, (.42, .24, .16)); U = base_torso(l, "camisa"); hilo = (.95, .93, .87)
    for q in ("frente", "espalda", "mangaDer", "mangaIzq"): l.dobladillo(U[q][-1], (0, -1), 11)
    x, y, w, h = K.C_CUELLO; l.multiplicar(l.caja(x - 6, y - 4, w + 12, h + 8, .5) * .08, (.8, .8, .8)); l.puntadas([(x, y + h - 6), (x + w, y + h - 6)], color=hilo); l.multiplicar(.55 * np.exp(-((l.y - (y + 10)) / 9.) ** 2) * l.caja(x - 6, y - 4, w + 12, h + 8), (.68, .60, .46)); l.multiplicar(.35 * np.exp(-((l.y - (y + h * .27)) / 3.) ** 2) * l.caja(x - 6, y - 4, w + 12, h + 8), (.6, .55, .5))
    x, y, w, h = K.C_TAPETA
    for k in (4, h - 4): l.puntadas([(x, y + k), (x + w, y + k)], color=hilo)
    parche(l, K.C_BOLSILLO, hilo, doble=False); x, y, w, h = K.C_BOLSILLO; l.puntadas([(x, y + 22), (x + w, y + 22)], color=hilo); l.costura([[(x, y + 25), (x + w, y + 25)]], .8)
    x, y, w, h = K.C_PUNO; m = l.caja(x - 4, y - 3, w + 8, h + 6, .5); l.multiplicar(m * .12, (.8, .8, .8)); l.puntadas([(x, y + 7), (x + w, y + 7)], color=hilo); l.puntadas([(x, y + h - 7), (x + w, y + h - 7)], color=hilo)
    x, y, w, h = K.C_INTERIOR; m = l.caja(x - 6, y - 6, w + 12, h + 8, .5); s_ = np.sin(l.x * 2 * np.pi / 6.); l.mezclar(m, (.84, .81, .73)); l.alto = l.alto * (1 - m) + m * .6 * s_; l.multiplicar(m * .14 * (s_ < -.2), (.6, .58, .55)); l.multiplicar(m * .5 * suave(.45, .75, ruido(1024, 60, 5, 4)), (.82, .74, .56)); l.zona(m, 2)
    x, y, r_ = K.C_BOTON; d = np.hypot(l.x - x, l.y - y); m = suave(r_ + 4, r_ + 3, d); l.mezclar(m, (.86, .82, .72)); l.alto *= 1 - m; l.alto -= 2 * m * np.exp(-((d - r_ * .7) / 2.) ** 2); l.multiplicar(m * .5 * np.exp(-((d - r_ * .68) / 1.6) ** 2), (.4, .36, .3)); l.zona(m, 2)
    for a, b in ((-3, -3), (3, -3), (-3, 3), (3, 3)): l.multiplicar(suave(2., 1.2, np.hypot(l.x - x - a, l.y - y - b)), (.2, .16, .12))
    l.guardar("torso_camisa")


def parche(l, c, hilo, zona=None, borde=7, doble=True, tela=1.):
    x, y, w, h = c; m = l.caja(x - 4, y - 4, w + 8, h + 8, .5); l.multiplicar(m * .10, (.8, .78, .74)); p = lambda k: [(x + k, y + k), (x + w - k, y + k), (x + w - k, y + h - k), (x + k, y + h - k), (x + k, y + k)]
    d = l.lejos(p(0)); l.multiplicar(.42 * np.exp(-(d / 4.) ** 2), (.62, .58, .52)); l.color += (.05 * np.exp(-((d - 3) / 2.) ** 2) * m)[..., None]; l.puntadas(p(borde), color=hilo, zona=zona)
    if doble: l.puntadas(p(borde + 5), color=hilo, zona=zona)


def base_piernas(l, tipo, hilo, zona=None, F=None):
    F = F or L.F; U = {k: px(v) for k, v in L.uv_piernas(tipo, F).items()}; K = L.K; C = L.C
    for q in ("Der", "Izq"):
        u = U[q]; l.costura([u[:, 24]], 1.5); l.costura([u[K - 1:, 0], u[K - 1:, -1]], 1.3); l.costura([u[:K, 0], u[:K, -1]], 1.4); s_ = 1 if q == "Der" else -1
        l.puntadas(u[K - 1:, 24] + [6 * s_, 0], color=hilo, zona=zona); l.puntadas(u[6:K, -1] + [-6 * s_, 0], color=hilo, zona=zona)
        # mugre: cola, muslos, bragueta y ruedo
        a = u[18, 38]; l.multiplicar(.35 * np.exp(-(((l.x - a[0]) / 80) ** 2 + ((l.y - a[1]) / 70) ** 2)), (.62, .55, .45)); b = u[K + 8, 12]; l.multiplicar(.28 * np.exp(-(((l.x - b[0]) / 55) ** 2 + ((l.y - b[1]) / 90) ** 2)), (.66, .58, .46)); l.multiplicar(.5 * np.exp(-l.lejos(u[-1]) / 40.) * ruido(l.S, 60, l.sem + 60), (.5, .42, .33))
        ma = np.exp(-(((l.x - u[K, 0, 0]) / 90) ** 2 + ((l.y - u[K, 0, 1]) / 60) ** 2)) + np.exp(-(((l.x - u[K, -1, 0]) / 90) ** 2 + ((l.y - u[K, -1, 1]) / 60) ** 2)); l.arrugar(3.5, (60, 16), .5 * s_, 3, np.clip(ma, 0, 1))
    return U


def pretina(l, U, hilo, zona=None, fila=5):
    for q in ("Der", "Izq"):
        u = U[q]; y = u[fila, 0, 1]; d = np.abs(l.y - y); en = (l.x > u[:, :, 0].min()) & (l.x < u[:, :, 0].max()); l.alto -= 1.4 * np.exp(-(d / 1.8) ** 2) * en; l.multiplicar(.45 * np.exp(-(d / 2.) ** 2) * en, (.4, .37, .34)); l.puntadas([(u[0, :, 0].min(), y - 5), (u[0, :, 0].max(), y - 5)], color=hilo, zona=zona)


def bragueta(l, U, hilo, zona=None):
    u = U["Der"]; x, y0, y1 = u[0, 0, 0], u[5, 0, 1], u[20, 0, 1]; c = [(x + 24, y0), (x + 24, y1 - 26), (x + 20, y1 - 12), (x + 11, y1 - 3), (x + 1, y1)]
    l.puntadas(c, color=hilo, zona=zona); l.puntadas(np.array(c) - [4, 3], color=hilo, zona=zona); l.multiplicar(.5 * np.exp(-(l.lejos([(x + 1, y0), (x + 1, y1)]) / 2.2) ** 2), (.35, .33, .3)); l.alto -= 1.6 * np.exp(-(l.lejos([(x + 1, y0), (x + 1, y1)]) / 2.) ** 2)


def bolsillo_adelante(l, U, hilo, zona=None, curvo=False):
    for q in ("Der", "Izq"):
        u = U[q]; a, b = u[5, 11], u[17, 22]; t = np.linspace(0, 1, 14)[:, None]; m = np.array([a[0] + (b[0] - a[0]) * .15, b[1] - 4]) if curvo else (a + b) / 2; li = (1 - t) ** 2 * a + 2 * t * (1 - t) * m + t * t * b
        d = l.lejos(li); l.multiplicar(.55 * np.exp(-(d / 2.4) ** 2), (.33, .3, .28)); l.alto -= 2. * np.exp(-(d / 2.) ** 2); s_ = np.sign(a[0] - b[0]); l.puntadas(li + [s_ * 6, 3], color=hilo, zona=zona); l.puntadas(li + [s_ * 11, 5], color=hilo, zona=zona); l.color += (.05 * np.exp(-((d - 3) / 2.) ** 2))[..., None]


def cuero(l, c, zona=0, semilla=0):
    x, y, w, h = c; m = l.caja(x - 3, y - 3, w + 6, h + 6, .5); l.color = l.color * (1 - m[..., None]) + .88 * m[..., None]; l.alto *= 1 - m; l.zona(m, zona); r = ruido(l.S, 14, 70 + semilla, 4); l.multiplicar(m * .5 * suave(.5, .8, r), (.55, .5, .46)); l.alto += m * 1.4 * (r - .5); l.rug = l.rug * (1 - m) + .55 * m; l.color += (m * .2 * suave(.35, .2, r))[..., None]


def short():
    l = Lienzo(1024, 12); l.sarga(.8, 4.); l.usar(.5); l.arrugar(1.6, (90, 22), .25, 1, suave(.4, .75, ruido(l.S, 150, l.sem + 77, 3))); hilo = (1., .97, .88); U = base_piernas(l, "short", hilo); pretina(l, U, hilo); bragueta(l, U, hilo); bolsillo_adelante(l, U, hilo)
    for q in ("Der", "Izq"): d = l.dobladillo(U[q][-1], (0, -1), 20, False); l.color += (.12 * np.exp(-(d / 3.) ** 2))[..., None]
    l.salpicar(30, 8, fuerza=.5); l.manchas(5, 26, .4, (.55, .45, .33), 14, np.concatenate([U["Der"][8:, 4:20].reshape(-1, 2), U["Izq"][8:, 4:20].reshape(-1, 2)])); yb = 640
    m = l.caja(0, yb - 12, 1024, 400, .5); l.multiplicar(m * .04, (.8, .8, .8))
    parche(l, (20, yb, 200, 210), hilo); l.costura([[(120, yb + 8), (120, yb + 205)]], 1.6); parche(l, (20, yb + 225, 200, 80), hilo)
    for x in (48, 192): b = np.hypot(l.x - x, l.y - yb - 282) / 8; l.mezclar(suave(1.05, .9, b), (.42, .38, .32)); l.zona(suave(1.05, .9, b), 2); l.alto += 3 * suave(1.1, .7, b); l.multiplicar(np.exp(-((b - 1.2) / .3) ** 2) * .6, (.4, .4, .4))
    parche(l, (240, yb, 170, 180), hilo); l.costura([[(240, yb + 22), (410, yb + 22)]], 1.)
    cuero(l, (430, yb, 560, 36)); l.puntadas([(430, yb + 6), (990, yb + 6)], color=(.9, .85, .75)); l.puntadas([(430, yb + 30), (990, yb + 30)], color=(.9, .85, .75))
    hebilla(l, 430, yb + 46, 100, 58); x = 560; l.puntadas([(x + 4, yb + 50), (x + 4, yb + 100)], color=hilo); l.puntadas([(x + 16, yb + 50), (x + 16, yb + 100)], color=hilo)
    parche(l, (430, yb + 110, 560, 60), hilo, doble=False); l.guardar("piernas_short")


def jean():
    l = Lienzo(1024, 14); l.sarga(1.1, 3.4); l.color *= (1 - .10 * (np.sin(l.x * 2 * np.pi / 2.7 + 5 * ruido(1024, 60, 3)) > .3) * ruido(1024, 18, 4))[..., None]; l.usar(.4); hilo = (1., .95, .82); U = base_piernas(l, "jean", hilo, 0, L.FL); K = L.K; F = L.FL
    pretina(l, U, hilo, 0); bragueta(l, U, hilo, 0); bolsillo_adelante(l, U, hilo, 0, True)
    # azul más oscuro en los costados y la entrepierna, pelado en muslos, rodillas y cola
    l.multiplicar(.38 * np.ones((1024, 1024)), (.62, .66, .74)); R = ruido(1024, 30, 41, 4); y0 = U["Der"][-1, 0, 1]
    for q, s_ in (("Der", 1), ("Izq", -1)):
        u = U[q]; g = lambda f, c, rx, ry: np.exp(-(((l.x - u[f, c, 0]) / rx) ** 2 + ((l.y - u[f, c, 1]) / ry) ** 2))
        pel = np.clip(.75 * g(K + 10, 12, 52, 130) + .85 * g(K + 26, 12, 46, 60) + .6 * g(18, 38, 62, 60) + .45 * g(K + 24, 37, 40, 150), 0, 1) * (.6 + .8 * R); l.color += (.30 * pel)[..., None] * np.array([1., .97, .90])
        l.arrugar(3.2, (46, 13), .30 * s_, 5 + s_, np.clip(g(K + 3, 9, 70, 40), 0, 1)); l.arrugar(3., (40, 12), -.2 * s_, 8, np.clip(g(K + 27, 37, 70, 60), 0, 1) * (l.y < y0 + 6)); l.arrugar(2.4, (60, 13), .06, 9, suave(y0 - 130, y0 - 40, l.y) * (l.y < y0 + 6))
        a = u[K + 26, 12]; ro = np.hypot((l.x - a[0]) / 34, (l.y - a[1] - 4) / 17) + (ruido(1024, 12, 44, 3) - .5) * .9     # rodilla rota: hilos blancos cruzados
        if s_ > 0: m = suave(1., .8, ro); l.multiplicar(m, (.42, .40, .42)); h = (np.sin(l.y * 2 * np.pi / 4.6 + 2 * R) > -.1) * m; l.mezclar(h * .9, (.98, .97, .93)); l.zona(h * .8, 2); l.alto += 1.4 * h - 1.2 * m; l.color += (.35 * np.exp(-((ro - 1.05) / .13) ** 2))[..., None]
        d = l.dobladillo(u[-1], (0, -1), 15, False, 0); l.color += (.20 * np.exp(-(d / 3.) ** 2) + .12 * np.exp(-((d - 15) / 3.) ** 2))[..., None]
    l.multiplicar(.55 * suave(y0 - 70, y0, l.y + 50 * (R - .5)) * (l.y < y0 + 8), (.66, .52, .38)); l.salpicar(26, 9, fuerza=.45); l.manchas(4, 24, .45, (.50, .42, .32), 17, U["Izq"][K:K + 30, 4:20].reshape(-1, 2))
    yb = 868; parche(l, (20, yb, 150, 140), hilo, 0); l.color += (.12 * l.caja(28, yb + 24, 130, 108, 16))[..., None]; l.puntadas([(28, yb + 50), (95, yb + 78), (162, yb + 50)], color=hilo, zona=0); l.costura([[(20, yb + 18), (170, yb + 18)]], 1.)
    cuero(l, (190, yb, 800, 34), 2, 3); l.multiplicar(l.caja(187, yb - 3, 806, 40, .4), (.40, .28, .20)); l.puntadas([(190, yb + 6), (990, yb + 6)], color=(.62, .5, .36), zona=2); l.puntadas([(190, yb + 28), (990, yb + 28)], color=(.62, .5, .36), zona=2)
    hebilla(l, 190, yb + 44, 100, 58)
    for x in (314, 326): l.puntadas([(x, yb + 48), (x, yb + 98)], color=hilo, zona=0)
    l.color += (.22 * l.caja(347, yb + 57, 646, 76, .5))[..., None]; parche(l, (350, yb + 60, 640, 70), hilo, 0, doble=False); l.guardar("piernas_jean")


def jogging():
    l = Lienzo(1024, 15); l.punto(1.4); l.usar(.5); r = ruido(1024, 3., 90, 2); l.multiplicar(.30 * suave(.55, .75, r), (.72, .72, .74)); l.arrugar(1.6, (90, 24), 1.2, 1, suave(.4, .75, ruido(1024, 160, 92, 3))); hilo = (.96, .95, .93); K, F = L.K, L.FL
    U = {k: px(v) for k, v in L.uv_piernas("jogging", F).items()}; R = ruido(1024, 30, 41, 4)
    for q, s_ in (("Der", 1), ("Izq", -1)):
        u = U[q]; x0, x1 = u[:, :, 0].min(), u[:, :, 0].max(); en = l.caja(x0 - 5, 0, x1 - x0 + 10, 1024, .4); g = lambda f, c, rx, ry: np.exp(-(((l.x - u[f, c, 0]) / rx) ** 2 + ((l.y - u[f, c, 1]) / ry) ** 2)); l.costura([u[K - 1:, 0], u[K - 1:, -1]], 1.2); l.costura([u[:K, 0], u[:K, -1]], 1.2)
        xc = u[0, 24, 0]; ye = u[86, 0, 1]; yc = u[5, 0, 1]; fr = en * (l.y > yc) * (l.y < ye)                                 # dos franjas al costado
        for k in (-13, 13): m = fr * suave(9, 7.6, np.abs(l.x - xc - k)); l.mezclar(m * .85, (.95, .94, .92)); l.zona(m * (1 - .55 * suave(.62, .75, R)), 0); l.alto += .7 * m; l.multiplicar(.35 * fr * np.exp(-((np.abs(l.x - xc - k) - 9) / 1.2) ** 2), (.4, .4, .42))
        c = np.array([u[7, 14] + [4 * s_, 0], u[21, 19]]); d = l.lejos(c); l.multiplicar(.6 * np.exp(-(d / 2.4) ** 2), (.3, .3, .3)); l.alto -= 2 * np.exp(-(d / 2.) ** 2); l.puntadas(c - [6 * s_, 0], color=hilo)
        for a, b in ((u[0, 0, 1], yc), (ye, u[-1, 0, 1])):                                                                        # elásticos: frunces verticales
            m = en * suave(a - 4, a, l.y) * suave(b + 1, b - 1, l.y); w = np.sin(l.x * 2 * np.pi / 7.5 + 3 * ruido(1024, 30, 7)); l.alto += 1.7 * m * w; l.multiplicar(.30 * m * (w < -.2), (.55, .55, .56)); [l.multiplicar(.35 * en * np.exp(-((l.y - (a + (b - a) * z)) / 1.3) ** 2), (.5, .5, .5)) for z in (.36, .68)]
        for y, s2 in ((yc, 1), (ye, -1)): z = (l.y - y) * s2; m = en * suave(-1, 1, z) * np.exp(-np.maximum(z, 0) / 12.); w = np.sin(l.x * 2 * np.pi / 15 + 4 * ruido(1024, 40, 8)); l.alto += 1.3 * m * w; l.multiplicar(.12 * m * (w < 0), (.6, .6, .6)); l.multiplicar(.5 * en * np.exp(-(z / 1.8) ** 2), (.4, .4, .4))
        bo = np.clip(.8 * g(K + 26, 12, 48, 70) + .8 * g(18, 38, 66, 62), 0, 1); l.multiplicar(bo * .3 * (.5 + R), (.70, .64, .54)); l.alto += .5 * bo * suave(.55, .75, r); l.arrugar(1.3, (70, 26), .25 * s_, 5, g(K + 3, 9, 70, 40)); l.transpirar(u[K, 0, 0], u[K, 0, 1], 60, 42, .55); l.multiplicar(.35 * en * suave(ye - 40, ye + 50, l.y + 60 * (R - .5)), (.66, .56, .44))
    l.manchas(3, 22, .32, (.66, .54, .40), 18, np.concatenate([U["Der"][12:K + 26, 3:18].reshape(-1, 2), U["Izq"][12:K + 26, 3:18].reshape(-1, 2)])); l.salpicar(18, 11, fuerza=.4); cordon(l, (20, 868, 24, 130), 1); l.guardar("piernas_jogging")


def hebilla(l, x, y, w, h):
    m = l.caja(x, y, w, h, .4); l.mezclar(m, (.62, .60, .55)); l.zona(m, 2); l.metal = np.maximum(l.metal, m * .85); l.rug = l.rug * (1 - m) + .42 * m; l.alto *= 1 - m; r = ruido(l.S, 12, 99, 3); l.multiplicar(m * .6 * suave(.5, .75, r), (.55, .42, .3)); l.rug += m * .25 * suave(.5, .75, r)
    a = l.caja(x + w * .28, y + h * .3, w * .44, h * .4, .6); l.multiplicar(a * .85, (.2, .16, .13)); l.metal *= 1 - a; l.alto -= 3 * a


def base_calzado(l, tipo):
    """Capellada pintada por posición: devuelve (máscara, p) con p = punto 3D de cada píxel (horma del neutro, pie derecho)."""
    import calzado as Z
    h = Z.horma(Z.Maniqui("neutro"), tipo); Q = h["Q"]; x, y, w, hh = Z.CAJA["capellada"]; c = np.clip((l.x - x) / w, 0, 1) * (Z.NC - 1); f = np.clip(1 - (l.y - y) / hh, 0, 1) * (len(Q) - 1)
    p = np.stack([nd.map_coordinates(Q[..., k], [f, c], order=1) for k in range(3)], -1); p[..., 2] -= Q[..., 2].min(); return l.caja(x - 5, y - 5, w + 10, hh + 10, .4), p, h, Z


def goma(l, c, semilla, claro=.86):
    x, y, w, h = c; m = l.caja(x - 4, y - 2, w + 8, h + 4, .4); l.color = l.color * (1 - m[..., None]) + claro * m[..., None]; l.alto *= 1 - m; l.zona(m, 0); l.rug = l.rug * (1 - m) + .72 * m; l.multiplicar(m * .55 * suave(.4, .85, ruido(l.S, 36, semilla, 4)), (.55, .47, .37)); return m


def cordon(l, c, zona):
    x, y, w, h = c; m = l.caja(x - 3, y - 3, w + 6, h + 6, .4); l.color = l.color * (1 - m[..., None]) + .9 * m[..., None]; l.alto *= 1 - m; l.zona(m, zona); t = np.sin((l.x + l.y) * 2 * np.pi / 5) * np.sin((l.x - l.y) * 2 * np.pi / 5); l.alto += m * 1.2 * t; l.multiplicar(m * (.25 * (t < 0) + .35 * ruido(l.S, 24, 5)), (.6, .54, .46))


def zapatillas():
    l = Lienzo(512, 21); l.sarga(.5, 4.); m, p, h, Z = base_calzado(l, "zapatillas"); X, Y, z = p[..., 0], p[..., 1], p[..., 2]; C = Z.CAJA; u = np.clip((l.x - C["capellada"][0]) / C["capellada"][2], 0, 1); med = np.abs(u - .5) * 2; r = ruido(512, 40, 3, 4)
    # puntera de goma
    a = .062 - .10 * np.abs(X - X[m > .5].mean()) ** 1.; g = m * suave(.004, -.001, z - a); l.color = l.color * (1 - g[..., None]) + .9 * g[..., None]; l.alto = l.alto * (1 - g) + 2.2 * g; l.zona(g, 0); l.rug = l.rug * (1 - g) + .6 * g; l.multiplicar(m * .5 * np.exp(-((z - a - .002) / .002) ** 2), (.3, .28, .26))
    # refuerzo de los ojales, talonera y rayo del costado
    oj = m * suave(.21, .195, med) * suave(.0, .004, z - a - .012); borde = m * np.exp(-((med - .205) / .012) ** 2) * (z > a + .012); l.alto += 1.6 * oj; l.multiplicar(.6 * borde, (.35, .33, .3)); l.color *= (1 - .08 * oj)[..., None]
    for s_ in (-1, 1):
        for k in range(5): q = np.hypot(l.x - (C["capellada"][0] + C["capellada"][2] * (.5 + s_ * .078)), (l.y - (C["capellada"][1] + 30 + k * 36)) * 1.); l.multiplicar(m * suave(5, 3.6, q), (.18, .17, .16)); l.alto += 1.6 * m * np.exp(-((q - 5) / 1.2) ** 2)
    ta = m * suave(.86, .875, med); l.zona(ta, 1); l.alto += 1.5 * ta; l.multiplicar(.55 * m * np.exp(-((med - .865) / .008) ** 2), (.35, .33, .3))
    for s_ in (-1, 1):
        cx = C["capellada"][0] + C["capellada"][2] * (.5 + s_ * .285); y0 = C["capellada"][1]; pol = np.array([(16, 70), (-24, 172), (4, 172), (-34, 292), (46, 142), (16, 142), (50, 70)], float) * [s_, 1] + [cx, y0]; b = l.dentro(pol, .6); l.zona(b, 1); l.alto += 1.4 * b; l.puntadas(np.concatenate([pol, pol[:1]]), 3.5, 2, .8, (.9, .87, .8))
    l.multiplicar(m * .55 * suave(.046, .024, Y + .022 * (r - .5)), (.5, .41, .32)); l.multiplicar(m * .25 * suave(.45, .8, r), (.62, .55, .45)); l.multiplicar(m * .30 * suave(.10, .13, Y), (.6, .56, .5)); l.arrugar(1.6, (26, 7), 0, 2, m * np.exp(-((z - .085) / .018) ** 2)); l.multiplicar(m * g * suave(.45, .8, ruido(512, 22, 8, 4)) * .35, (.5, .44, .37))
    # suela
    x, y, w, hh = c = C["suela"]; k = goma(l, c, 9); l.zona(k * suave(1.2, .6, np.abs(l.y - y - hh * .36) / 2.6), 1); l.alto -= 1.3 * k * np.exp(-((np.abs(l.y - y - hh * .36) - 3) / 1.) ** 2); d = (l.y > y + hh * .62) & (np.sin(l.x * 2 * np.pi / 9) > .1); l.alto += k * 1.8 * nd.gaussian_filter(d.astype(float), .7); l.multiplicar(k * .6 * suave(y + hh * .45, y + hh, l.y + 14 * (r - .5)), (.42, .34, .26)); l.salpicar(20, 4, fuerza=.6)
    x, y, w, hh = c = C["planta"]; k = goma(l, c, 12, .7); t = np.abs(((l.x + np.abs((l.y - y) % 40 - 20)) % 18) - 9); l.alto += k * 3 * suave(5, 3, t); l.multiplicar(k * .5 * suave(3, 6, t), (.4, .35, .3)); cordon(l, C["cordon"], 0)
    x, y, w, hh = c = C["lengua"]; k = l.caja(x - 3, y - 3, w + 6, hh + 6, .4); l.zonas *= (1 - k)[..., None]; l.multiplicar(k * .35 * suave(.4, .8, r), (.6, .54, .45)); b = l.caja(x + w * .25, y + 14, w * .5, 26, .6); l.zona(b, 1); l.alto += 1.5 * b; l.puntadas([(x + 8, y + hh), (x + 8, y + 8), (x + w - 8, y + 8), (x + w - 8, y + hh)], 3.5, 2.)
    x, y, w, hh = C["forro"]; k = l.caja(x - 3, y - 3, w + 6, hh + 6, .4); l.zonas *= (1 - k)[..., None]; l.multiplicar(k * .7, (.62, .56, .48)); l.guardar("pies_zapatillas", 1.2)


def botas():
    l = Lienzo(512, 22); l.rug[:] = .58; r = ruido(512, 6, 4, 3); R = ruido(512, 44, 6, 4); l.alto += 1.1 * (r - .5); l.color *= (1 + .10 * (r - .5))[..., None]; m, p, h, Z = base_calzado(l, "botas"); X, Y, z = p[..., 0], p[..., 1], p[..., 2]; C = Z.CAJA; x0, y0, w0, h0 = C["capellada"]; u = np.clip((l.x - x0) / w0, 0, 1); med = np.abs(u - .5) * 2
    a = .075 - .9 * np.abs(X - X[m > .5].mean()) ** 1.6; j = z - a
    for q in (0., .0035): l.color += (.10 * m * np.exp(-((j - .003 - q) / .0007) ** 2) * (np.sin(l.x * 2 * np.pi / 6) > -.2))[..., None]
    l.alto += 1.8 * m * suave(.001, -.001, j); l.multiplicar(m * .55 * np.exp(-((j - .0005) / .0012) ** 2), (.35, .32, .3))
    oj = m * suave(.215, .20, med) * (j > .008); l.alto += 1.6 * oj; l.multiplicar(m * .6 * np.exp(-((med - .212) / .01) ** 2) * (j > .008), (.3, .27, .25))
    for s_ in (-1, 1):
        for k in range(8): q = np.hypot(l.x - (x0 + w0 * (.5 + s_ * .08)), l.y - (y0 + 16 + k * 25)); b = m * suave(5.4, 4.4, q); l.mezclar(b, (.72, .66, .5)); l.zona(b, 2); l.metal = np.maximum(l.metal, b * .8); l.rug = l.rug * (1 - b) + .4 * b; l.multiplicar(m * suave(3, 2, q), (.12, .11, .1)); l.alto += 1.6 * m * np.exp(-((q - 4.4) / 1.2) ** 2)
    ta = m * suave(.80, .815, med) * suave(.12, .115, Y + .02 * med); l.alto += 1.8 * ta; l.multiplicar(m * .5 * (np.abs(nd.gaussian_filter(ta, 1.2) - .5) < .22), (.4, .36, .33)); cu = m * suave(y0 + 24, y0 + 22, l.y); l.alto += 1.8 * cu; l.multiplicar(m * .5 * np.exp(-((l.y - y0 - 24) / 1.6) ** 2), (.35, .32, .3)); l.puntadas([(x0, y0 + 19), (x0 + w0, y0 + 19)], 4, 2.4, .9, (.95, .86, .66))
    # cuero gastado: puntera pelada, arrugas del empeine, barro
    l.color += (.45 * m * suave(.52, .72, ruido(512, 22, 12, 4)) * suave(.06, .0, z))[..., None] * np.array([1., .86, .68]); l.color += (.16 * m * suave(.55, .8, R))[..., None]; l.arrugar(3., (34, 9), 0, 2, m * np.exp(-((z - .10) / .03) ** 2)); l.arrugar(2., (40, 14), .1, 3, m * suave(.09, .11, Y) * .8); l.multiplicar(m * .8 * suave(.058, .030, Y + .03 * (R - .5)), (.62, .50, .38)); l.rug += .3 * m * suave(.058, .030, Y); l.multiplicar(m * .4 * suave(.5, .2, R), (.62, .56, .5))
    x, y, w, hh = c = C["suela"]; k = goma(l, c, 9, .92); l.puntadas([(x, y + 6), (x + w, y + 6)], 4, 2.5, 1.2, (1., .95, .8), zona=2); d = (l.y > y + hh * .45) & (np.sin(l.x * 2 * np.pi / 16) > -.2); l.alto += k * 3 * nd.gaussian_filter(d.astype(float), .8); l.color += (k * .5 * suave(y + hh * .3, y + hh, l.y + 20 * (R - .5)))[..., None] * np.array([1.0, .8, .6])
    x, y, w, hh = c = C["planta"]; k = goma(l, c, 12, .9); d = (np.sin(l.x * 2 * np.pi / 22) > -.3) & (np.abs(l.y - y - hh / 2) > 7); l.alto += k * 3.5 * nd.gaussian_filter(d.astype(float), 1.); cordon(l, C["cordon"], 1)
    x, y, w, hh = c = C["lengua"]; k = l.caja(x - 3, y - 3, w + 6, hh + 6, .4); l.multiplicar(k * .3, (.7, .66, .6)); l.puntadas([(x + 8, y + hh), (x + 8, y + 8), (x + w - 8, y + 8), (x + w - 8, y + hh)], 4, 2.4, .9, (.95, .86, .66)); x, y, w, hh = C["forro"]; l.multiplicar(l.caja(x - 3, y - 3, w + 6, hh + 6, .4) * .6, (.6, .52, .45)); l.guardar("pies_botas", 1.3)


if __name__ == "__main__":
    for q in sys.argv[1:] or ["remera", "musculosa", "camisa", "short", "jean", "jogging", "zapatillas", "botas"]: globals()[q]()
