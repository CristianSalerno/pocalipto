"""Sintonías de la radio, tintineo de monedas y las primeras canciones SIN VOZ (23/12/2026), por código, sin nada de fuera.
Las canciones de aquí ya NO están en el juego (28/12/2026): las reemplazan las cantadas de cantar.py.
  python3 tools/propaganda/canciones.py            -> sintonías y tintineos
  python3 tools/propaganda/canciones.py viejas     -> además las canciones sin voz y sus fichas, en _a_borrar/canciones_sin_voz/
La voz es un coro de «oh» y «ah»: la letra sale en los subtítulos."""
import os
import sys

import numpy as np
from scipy.signal import butter, lfilter, sosfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from locutor import HZ, RAIZ, banda, guardar, nivel  # noqa: E402

A = np.random.default_rng(1961)
MAYOR = [0, 2, 4, 5, 7, 9, 11]
MENOR = [0, 2, 3, 5, 7, 8, 10]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def sobre(n, sube, baja):
    e = np.ones(n)
    a, b = min(n, int(sube * HZ)), min(n, int(baja * HZ))
    e[:a] *= np.linspace(0, 1, a)
    e[n - b:] *= np.linspace(1, 0, b)
    return e


def sierra(f, n, armonicos, caida=1.0, vib=0.0, desfase=0.0):
    tt = np.arange(n) / HZ
    fase = 2 * np.pi * f * (tt + vib * 0.0009 * np.sin(2 * np.pi * 5.3 * tt + desfase)) + desfase
    y = np.zeros(n)
    for k in range(1, armonicos + 1):
        if f * k > HZ * 0.45:
            break
        y += np.sin(k * fase + k * desfase) / k ** caida
    return y


def acordeon(m, s):
    n = int((s + 0.05) * HZ)
    y = sierra(hz(m), n, 14, 0.9) + sierra(hz(m) * 1.006, n, 14, 0.9, 0, 1.0) + 0.4 * sierra(hz(m + 12) * 0.998, n, 7, 1.0, 0, 2.0)
    return y * sobre(n, 0.03, 0.06) * 0.16


def tuba(m, s):
    n = int(s * HZ)
    y = sierra(hz(m), n, 7, 1.25, 0.3)
    return y * sobre(n, 0.025, 0.08) * np.exp(-np.arange(n) / HZ * 1.4) * 0.55


def metal(m, s):
    n = int(s * HZ)
    y = sierra(hz(m), n, 18, 0.75, 1.0) + sierra(hz(m) * 0.996, n, 18, 0.75, 1.0, 0.7)
    claro = sosfilt(butter(2, 2600, fs=HZ, output="sos"), y)
    apag = sosfilt(butter(2, 900, fs=HZ, output="sos"), y)
    e = np.clip(np.arange(n) / HZ / 0.05, 0, 1) * np.exp(-np.arange(n) / HZ * 1.2)
    return (claro * e + apag * (1 - e)) * sobre(n, 0.02, 0.05) * 0.16


def balalaika(m, s, tremolo=True):
    """Cuerda pulsada (Karplus-Strong), con el repique propio del instrumento en las notas largas."""
    n = int((s + 0.25) * HZ)
    y = np.zeros(n)
    N = int(HZ / hz(m))
    cada = int(0.092 * HZ) if tremolo and s > 0.3 else n
    for ini in range(0, int(s * HZ), cada):
        q = n - ini
        exc = np.zeros(q)
        exc[:min(N, q)] = A.uniform(-1, 1, min(N, q))
        a = np.zeros(N + 2)
        a[0], a[N], a[N + 1] = 1, -0.496, -0.496
        y[ini:] += lfilter([1.0], a, exc) * (0.8 + 0.2 * A.random())
    return y * sobre(n, 0.001, 0.2) * 0.3


FORM = {"oh": ((450, 90), (800, 110), (2500, 200)), "ah": ((700, 100), (1150, 130), (2500, 220)), "u": ((330, 80), (750, 110), (2300, 200))}


def coro(m, s, vocal="oh", cuantos=4):
    n = int((s + 0.06) * HZ)
    y = np.zeros(n)
    for v in range(cuantos):
        y += sierra(hz(m) * (1 + A.normal() * 0.005), n, 24, 1.05, 1.0 + A.random(), A.random() * 6)
    z = np.zeros(n)
    for (f, b), g in zip(FORM[vocal], (1.0, 0.7, 0.28)):
        z += banda(y, f - b, f + b, 1) * g
    return z * sobre(n, 0.06, 0.09) * 0.26 / cuantos * 3


def bombo():
    tt = np.arange(int(0.25 * HZ)) / HZ
    return np.sin(2 * np.pi * (52 * tt + 4 * (1 - np.exp(-tt * 40)))) * np.exp(-tt * 16) * 0.9


def caja():
    n = int(0.14 * HZ)
    return banda(A.standard_normal(n), 900, 7000) * np.exp(-np.arange(n) / HZ * 32) * 0.35


def platillo():
    n = int(0.5 * HZ)
    return banda(A.standard_normal(n), 3000, 9000) * np.exp(-np.arange(n) / HZ * 9) * 0.25


def poner(x, y, s):
    i = int(s * HZ)
    y = y[:max(0, len(x) - i)]
    x[i:i + len(y)] += y


# ---------------------------------------------------------------------------------------------- las canciones
# Notas: "grado:tiempos" (1 = tónica, 8 = octava, 0 = silencio, + detrás = medio tono arriba). Una línea de notas por verso.
CANCIONES = [
    dict(id="tractor", titulo="My Tractor Won't Start (But It's Ours)", es="Mi tractor no arranca (pero es nuestro)", bpm=138, comp=4, tono=55, modo=MAYOR, estilo="polka", solo=acordeon,
         A=["5:1 5:.5 6:.5 5:1 3:1 1:1 2:1 3:2", "4:1 4:.5 5:.5 4:1 2:1 7:1 6:1 5:2", "5:1 5:.5 6:.5 5:1 3:1 1:1 3:1 6:2", "5:1 4:.5 3:.5 2:1 4:1 3:1 2:1 1:2"],
         Aac=["1 1", "4 5", "1 4", "5 1"],
         B=["8:1.5 8:.5 7:1 6:1 5:1 3:1 5:2", "6:1.5 6:.5 5:1 4:1 3:1 1:1 3:2", "8:1.5 8:.5 7:1 6:1 5:1 6:1 7:2", "8:1 5:1 6:1 7:1 8:2 8:1 0:1"],
         Bac=["1 5", "4 1", "1 5", "5 1"],
         letra=[["My tractor has no engine, no wheels and no seat,", "but nobody can steal it: it's in every field we eat.", "They sent us a mechanic. He looked at it and cried.", "They sent us a priest later. It's him we keep inside."],
                ["It won't start, it won't start! But comrade, it is ours!", "We push it to the harvest, it only takes nine hours!", "It won't start, it won't start! We love it all the same!", "It has a hundred owners and nobody to blame!"],
                ["The horse came from the ministry to pull it through the mud.", "The horse is now the manager. He says he's making good.", "The wheat grew through the bonnet, a chicken runs the gears,", "it's reached the highest output it's had in fifteen years."],
                ["It won't start, it won't start! But comrade, it is ours!", "We'll plough beneath the moonlight, we'll plough beneath the showers!", "It won't start, it won't start! Now everybody shove!", "You cannot fix a tractor, but you can call it love!"]]),
    dict(id="volvian", titulo="March of Those Already Coming Back", es="Marcha de los que ya volvían", bpm=112, comp=4, tono=57, modo=MENOR, estilo="marcha", solo=metal,
         A=["1:1 1:.5 2:.5 3:1 1:1 5:2 4:1 3:1", "4:1 4:.5 3:.5 2:1 4:1 3:3 0:1", "1:1 1:.5 2:.5 3:1 5:1 8:2 7:1 6:1", "5:1 4:.5 3:.5 2:1 7+:1 1:3 0:1"],
         Aac=["1 1", "4 1", "1 6", "5 1"],
         B=["8:1.5 8:.5 8:1 7:1 6:2 4:2", "7:1.5 7:.5 7:1 6:1 5:2 3:2", "6:1.5 6:.5 5:1 4:1 5:1 6:1 5:2", "4:1 3:1 2:1 7+:1 1:3 0:1"],
         Bac=["6 4", "7 3", "4 5", "5 1"],
         letra=[["We marched off to the future with a flag and half a pie,", "and met another column that was slowly walking by.", "\"How is it, dear comrades, in the bright and shining land?\"", "They said \"Keep going, brothers!\" and they didn't lift a hand."],
                ["Left foot, right foot, whichever you have got!", "Forward, forward, to the very same old spot!", "They were coming back already while we were going there,", "but nobody had told us, because nobody would dare!"],
                ["The general was leading from a long, long way behind,", "with a map of where we should be, drawn by somebody blind.", "We conquered every puddle, we liberated snow,", "we got a lovely medal for not asking where to go."],
                ["Left foot, right foot, whichever you have got!", "Forward, forward, to the very same old spot!", "We are coming back already, please wave and look impressed,", "and if they ask \"How was it?\" say the future needs a rest!"]]),
    dict(id="fila", titulo="Waltz of the Queue", es="Vals de la fila", bpm=172, comp=3, tono=57, modo=MENOR, estilo="vals", solo=acordeon,
         A=["5:3 3:2 4:1 5:3 1:3", "6:3 4:2 5:1 6:3 0:3", "7:3 5:2 6:1 7:3 2:3", "3:2 2:1 1:2 7+:1 1:3 0:3"],
         Aac=["1 1 1 1", "4 4 4 4", "7 7 5 5", "5 5 1 1"],
         B=["8:2 7:1 8:2 5:1 8:3 8:3", "7:2 6:1 7:2 4:1 7:3 7:3", "6:2 5:1 6:2 3:1 6:3 5:3", "4:2 3:1 2:2 7+:1 1:3 0:3"],
         Bac=["1 1 1 1", "4 4 7 7", "6 6 5 5", "5 5 1 1"],
         letra=[["I met you in the bread line,", "you were number ninety-two.", "I was number ninety-seven", "and I pushed to stand by you."],
                ["Round and round the corner,", "one step more each year,", "no one knows what's selling,", "but, my darling, you are here."],
                ["We got married by the drainpipe,", "had a child beside the door.", "He is number ninety-nine now,", "and he's asking what it's for."],
                ["Round and round the corner,", "till the shutter's closing down.", "They ran out before we got there.", "It's the finest queue in town."]]),
    dict(id="turno", titulo="Hymn to Somebody Else's Shift", es="Himno al turno de otro", bpm=100, comp=4, tono=53, modo=MAYOR, estilo="himno", solo=metal,
         A=["1:1.5 3:.5 5:2 6:1 5:1 3:2", "4:1.5 5:.5 6:2 5:4", "6:1.5 5:.5 4:2 5:1 4:1 3:2", "2:1.5 3:.5 4:1 2:1 1:4"],
         Aac=["1 1", "4 1", "4 1", "5 1"],
         B=["8:2 8:1 7:1 6:2 6:2", "7:2 7:1 6:1 5:2 5:2", "6:2 4:1 5:1 6:1 7:1 8:2", "9:2 7:2 8:4"],
         Bac=["1 4", "5 1", "4 5", "5 1"],
         letra=[["O noble is the hammer, and glorious the drill,", "when held by someone other than me up on the hill.", "O sacred is the whistle that calls the men at four,", "and sacred is my blanket, and sacred is my snore."],
                ["Arise, somebody else! The nation needs your hands!", "Arise, somebody else! I'm sure he understands!", "I'd give my sweat and muscle, I'd give my very all,", "but it says here it's your turn. It's written on the wall!"],
                ["My comrade does the working, I do the being proud.", "He carries all the boilers, I carry on out loud.", "And when they hand the medals to him who did it best,", "I'll hold it for him gladly upon my rested chest."],
                ["Arise, somebody else! The nation needs your hands!", "Arise, somebody else! I'll cheer you from the stands!", "And if you drop from labour before the job is through,", "arise again, dear comrade! They've put you down for two!"]]),
    dict(id="papa", titulo="My Potato Glows", es="Mi papa brilla", bpm=126, comp=4, tono=62, modo=MENOR, estilo="baile", solo=balalaika,
         A=["1:.5 1:.5 3:1 2:.5 2:.5 5:1 4:1 3:1 2:2", "2:.5 2:.5 4:1 3:.5 3:.5 5:1 4:1 2:1 1:2", "1:.5 1:.5 3:1 2:.5 2:.5 5:1 6:1 5:1 8:2", "7:.5 6:.5 5:1 4:.5 3:.5 2:1 3:1 7+:1 1:2"],
         Aac=["1 5", "4 1", "1 6", "4 1"],
         B=["5:1 8:1 8:.5 7:.5 6:1 5:2 5:2", "4:1 7:1 7:.5 6:.5 5:1 4:2 4:2", "3:1 6:1 6:.5 5:.5 4:1 5:1 6:1 7:2", "8:.5 7:.5 6:.5 5:.5 4:1 7+:1 1:2 1:1 0:1"],
         Bac=["1 1", "4 7", "6 5", "4 1"],
         letra=[["I planted one potato behind the cooling tower,", "it came up with a sun tan and seven kinds of power.", "My grandma tried to peel it, it hummed a little song,", "now grandma has three elbows and says there's nothing wrong."],
                ["Hey! My potato glows! It lights up all the street!", "Hey! My potato glows! It's got the cutest feet!", "We read by it at supper, we dance by it till three,", "and if you love it, comrade, you'll glow the same as me!"],
                ["The doctor came to see it, he counted up to eight,", "then wrote \"In perfect order\" and ran out through the gate.", "It voted in the village, it won by quite a lot,", "it's kinder than the last one and it doesn't steal a jot."],
                ["Hey! My potato glows! You see it from the moon!", "Hey! My potato glows! It's going to hatch in June!", "So never waste a lamp bulb, so never fear the night,", "there's nothing on the table, but goodness, it is bright!"]]),
    dict(id="moneda", titulo="One Coin (Money Belongs to Everyone)", es="Una moneda (el dinero es de todos)", bpm=120, comp=4, tono=52, modo=MENOR, estilo="polka", solo=acordeon,
         A=["1:1 5:1 5:.5 4:.5 3:1 2:1 3:1 4:2", "4:1 4:.5 5:.5 6:1 4:1 5:3 0:1", "1:1 5:1 5:.5 4:.5 3:1 6:1 7:1 8:2", "7+:1 7+:.5 8:.5 7+:1 5:1 1:3 0:1"],
         Aac=["1 4", "4 5", "1 6", "5 1"],
         B=["8:2 5:2 6:1 5:1 4:2", "7:2 4:2 5:1 4:1 3:2", "6:1 6:1 5:1 4:1 5:1 6:1 7+:2", "8:1 7+:1 8:1 5:1 1:2 1:1 0:1"],
         Bac=["1 4", "7 3", "4 5", "5 1"],
         letra=[["Good evening to you, comrade, don't run, I've got no knees.", "I'm not a common beggar, I'm the owner, if you please.", "That jingle in your trousers, I heard it from the grave:", "it's yours and mine and everyone's, so kindly don't be brave."],
                ["One coin! One coin! Money belongs to all!", "One coin! One coin! We're waiting in the hall!", "You've two and I have none, friend, the sum is quickly done,", "so share it with the people! (The people is just one.)"],
                ["You threw it in the gutter, we jumped on it in pairs,", "now Boris has my shoulder and I have one of theirs.", "We fought for it as brothers, we bit it as a team,", "it's everybody's money, so everybody scream!"],
                ["One coin! One coin! Money belongs to all!", "One coin! One coin! We'll follow till you fall!", "And when you've nothing left, friend, no wallet and no shoe,", "get up and join the chorus! They'll all be asking you!"]]),
]


def notas(verso):
    sale = []
    for p in verso.split():
        g, d = p.split(":")
        mas = g.endswith("+")
        sale.append((int(g.rstrip("+")), mas, float(d)))
    return sale


def midi(c, grado, mas=False):
    g = grado - 1
    return c["tono"] + 12 * (g // 7) + c["modo"][g % 7] + (1 if mas else 0)


def acorde(c, g):
    t = [midi(c, g), midi(c, g + 2), midi(c, g + 4)]
    if c["modo"] is MENOR and g == 5:
        t[1] += 1
    return t


def tocar(c):
    neg = 60.0 / c["bpm"]
    com = c["comp"]
    por_verso = 2 if com == 4 else 4  # compases de cada verso
    intro = por_verso
    total = intro + 4 * 4 * por_verso + 1
    x = np.zeros(int((total * com * neg + 1.6) * HZ))
    letra = []

    def base(compas, g, fuerte):
        t0 = compas * com * neg
        ac = acorde(c, g)
        raiz = ac[0] - 12 if ac[0] - 12 >= 40 else ac[0]
        est = c["estilo"]
        if est == "vals":
            poner(x, tuba(raiz if compas % 2 == 0 else raiz + (7 if raiz < 48 else -5), neg * 1.4), t0)
            for q in (1, 2):
                for m in ac:
                    poner(x, acordeon(m, neg * 0.45) * 0.55, t0 + q * neg)
            if fuerte:
                poner(x, platillo() * 0.4, t0 + neg)
            return
        for q in range(4):
            if q % 2 == 0:
                poner(x, tuba(raiz if q == 0 else ac[2] - 12, neg * (0.8 if est != "himno" else 1.7)), t0 + q * neg)
                poner(x, bombo() * (0.8 if fuerte else 0.55), t0 + q * neg)
            if est in ("polka", "baile"):
                for m in ac:
                    poner(x, (balalaika(m, 0.12, False) * 0.6 if est == "baile" else acordeon(m, neg * 0.3) * 0.6), t0 + (q + 0.5 if est == "baile" else q | 1) * neg) if est == "baile" or q % 2 else None
                poner(x, caja() * (0.8 if fuerte else 0.5), t0 + (q + 0.5) * neg)
            elif est == "marcha":
                poner(x, caja(), t0 + q * neg)
                if q % 2:
                    for k in (0.5, 0.75):
                        poner(x, caja() * 0.55, t0 + (q + k) * neg)
                    for m in ac:
                        poner(x, metal(m, neg * 0.4) * 0.35, t0 + q * neg)
            elif est == "himno":
                if q == 0:
                    for m in ac:
                        poner(x, coro(m, neg * 3.9, "u", 3) * 0.8, t0)
                if fuerte and q == 3:
                    for k in (0, 0.33, 0.66):
                        poner(x, caja() * 0.7, t0 + (q + k) * neg)
        if fuerte and compas % 2 == 0:
            poner(x, platillo(), t0)

    def melodia(verso, compas, con_voz, fuerte, segunda):
        t0 = compas * com * neg
        for g, mas, d in notas(verso):
            s = d * neg
            if g:
                m = midi(c, g, mas)
                alto = m + 12 if c["solo"] in (balalaika, acordeon) and m < 66 else m
                poner(x, c["solo"](alto, s * 0.93) * (0.75 if con_voz else 1.25), t0)
                if con_voz:
                    v = m if m <= 67 else m - 12
                    vocal = "ah" if fuerte else "oh"
                    poner(x, coro(v, s * 0.95, vocal) * (1.5 if fuerte else 1.2), t0)
                    if fuerte or segunda:
                        abajo = midi(c, g - 2, False)
                        poner(x, coro(abajo if abajo <= 67 else abajo - 12, s * 0.95, vocal, 3) * 0.9, t0)
                    if fuerte:
                        poner(x, metal(m, s * 0.9) * 0.5, t0)
            t0 += s

    if c["id"] == "tractor":  # el motor que tose y no arranca
        for k, s in enumerate((0.0, 0.28, 0.5, 0.68, 0.84)):
            n = int(0.16 * HZ)
            poner(x, banda(A.standard_normal(n), 60, 420) * np.exp(-np.arange(n) / HZ * 18) * (1.6 - k * 0.2), s)
    else:
        for k in range(intro):
            ult = c["Aac"][3].split()
            base(k, int(ult[min(k, len(ult) - 1)]), False)
    melodia(c["A"][3], 0, False, False, False)
    compas = intro
    for parte in range(4):
        est = parte % 2 == 1
        for v in range(4):
            verso = (c["B"] if est else c["A"])[v]
            acs = [int(q) for q in (c["Bac"] if est else c["Aac"])[v].split()]
            for k in range(por_verso):
                base(compas + k, acs[k * len(acs) // por_verso], est)
            melodia(verso, compas, True, est, parte == 2)
            letra.append((round(compas * com * neg, 2), c["letra"][parte][v]))
            compas += por_verso
    for m in [midi(c, 1), midi(c, 3), midi(c, 5), midi(c, 8)]:
        poner(x, metal(m, neg * 1.8), compas * com * neg)
        poner(x, coro(m if m < 67 else m - 12, neg * 1.8, "ah", 3), compas * com * neg)
    poner(x, bombo() + 0, compas * com * neg)
    poner(x, platillo(), compas * com * neg)
    # disco gastado y radio vieja
    n = len(x)
    lloro = np.arange(n) + 14 * np.sin(2 * np.pi * 0.55 * np.arange(n) / HZ)
    x = np.interp(lloro, np.arange(n), x)
    eco = int(0.031 * HZ)
    x[eco:] += x[:-eco] * 0.22
    x = x / np.percentile(np.abs(x), 99.7)
    x = np.tanh(banda(x, 150, 4800) * 1.25)
    x += banda(A.standard_normal(n), 900, 6000) * 0.006
    for s in A.integers(0, n - 60, int(n / HZ * 3)):
        x[s:s + 40] += A.uniform(-0.12, 0.12) * np.exp(-np.arange(40) / 7.0)
    x[-int(0.5 * HZ):] *= np.linspace(1, 0, int(0.5 * HZ))
    return nivel(x, 0.15), letra


def sintonia(largo=True):
    """La sintonía de la radio y de los altavoces: cinco notas propias en metales y campana."""
    x = np.zeros(int((3.4 if largo else 2.6) * HZ))
    for k, (m, s, d) in enumerate([(62, 0, .22), (69, .24, .22), (67, .48, .22), (70, .72, .4), (69, 1.16, .9)]):
        poner(x, metal(m, d) * 1.4, s)
        poner(x, metal(m - 12, d), s)
        tt = np.arange(int(1.2 * HZ)) / HZ
        poner(x, sum(np.sin(2 * np.pi * hz(m + 12) * r * tt) * np.exp(-tt * (3 + 2 * r)) for r in (1, 2.76, 5.4)) * 0.12, s)
    x = np.tanh(banda(x, 350, 3800) * 1.8)
    return nivel(x, 0.16)


def tintineo(semilla, golpes):
    """Moneda de metal: modos de un disco pequeño, varios rebotes cada vez más seguidos."""
    a = np.random.default_rng(semilla)
    x = np.zeros(int(1.3 * HZ))
    s, hueco, f = 0.0, 0.2, 3100 * a.uniform(0.94, 1.06)
    for g in range(golpes):
        tt = np.arange(int(0.5 * HZ)) / HZ
        y = sum(np.sin(2 * np.pi * f * r * tt + a.random() * 6) * np.exp(-tt * c) * w
                for r, c, w in ((1, 11, 1), (1.012, 12, .6), (1.72, 17, .6), (2.33, 24, .5), (2.9, 34, .3)) if f * r < HZ * .47)
        poner(x, y * 0.72 ** g, s)
        s += hueco
        hueco *= 0.68
    return nivel(x, 0.11)


FICHAS = '''extends RefCounted
## LAS CANCIONES DE LA RADIO (23/12/2026). PROVISIONALES: la música es de código (tools/propaganda/canciones.py).
## PARA CAMBIAR UNA CANCIÓN: pon el archivo nuevo (.ogg, .mp3 o .wav) en assets/audio/radio/canciones/, escribe aquí su
## nombre en "archivo", su "duracion" en segundos, y ajusta los tiempos de la letra: [segundo en que empieza, verso].
## Suena sola en las radios de casa y en todos los vehículos con radio. Para añadir otra, copia una ficha entera.
## Un verso vacío ("") quita el subtítulo (para partes sin voz). Autor y licencia, en CREDITOS.md.

const CARPETA := "res://assets/audio/radio/canciones/"

const LISTA := [
'''


if __name__ == "__main__":
    txt = FICHAS
    VIEJAS = os.path.join(RAIZ, "_a_borrar/canciones_sin_voz")
    os.makedirs(VIEJAS, exist_ok=True)
    for c in CANCIONES if "viejas" in sys.argv else []:
        for k, v in enumerate(c["A"] + c["B"]):
            assert abs(sum(n[2] for n in notas(v)) - (8 if c["comp"] == 4 else 12)) < 1e-6, (c["id"], k)
        x, letra = tocar(c)
        guardar(os.path.join(VIEJAS, c["id"] + ".ogg"), x)
        print(c["id"], round(len(x) / HZ, 1))
        txt += '\t{\n\t\t"id": "%s", "titulo": "%s", "titulo_es": "%s",\n\t\t"archivo": "%s.ogg", "duracion": %.1f, "emisora": "Radio Unanimity", "provisional": true,\n\t\t"letra": [\n' % (c["id"], c["titulo"], c["es"], c["id"], len(x) / HZ)
        for k, (s, v) in enumerate(letra):
            if k % 4 == 0:
                txt += "\t\t\t# %s\n" % ("Estribillo" if k % 8 == 4 else "Estrofa")
            txt += '\t\t\t[%.2f, "%s"],\n' % (s, v.replace('"', '\\"'))
        txt += "\t\t],\n\t},\n"
    if "viejas" in sys.argv:
        open(os.path.join(VIEJAS, "fichas.gd.txt"), "w", encoding="utf-8").write(txt + "]\n")
    guardar(os.path.join(RAIZ, "assets/audio/radio/sintonia.ogg"), sintonia())
    guardar(os.path.join(RAIZ, "assets/audio/radio/sintonia_calle.ogg"), sintonia(False))
    guardar(os.path.join(RAIZ, "assets/audio/limosna/moneda_1.ogg"), tintineo(1, 6))
    guardar(os.path.join(RAIZ, "assets/audio/limosna/moneda_2.ogg"), tintineo(2, 5))
    guardar(os.path.join(RAIZ, "assets/audio/limosna/moneda_3.ogg"), tintineo(3, 3))
