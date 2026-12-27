"""Voces por código (23/12/2026): síntesis por formantes propia (estilo Klatt), sin voces ni servicios de fuera.
  python3 tools/propaganda/locutor.py radio     -> assets/audio/radio/voz/<id>.ogg      (textos de datos/radio.gd)
  python3 tools/propaganda/locutor.py limosna   -> assets/audio/limosna/<id>_<tono>.ogg  (textos de datos/limosna.gd)
Si un texto lleva una palabra nueva hay que añadirla a FONEMAS (avisa con su nombre)."""
import os
import re
import sys

import numpy as np
import soundfile
from numba import njit
from scipy.signal import butter, sosfilt

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
HZ = 22050
PASO = 110  # muestras por tramo de control (5 ms)

FONEMAS = dict(l.strip().split(None, 1) for l in """
alive AH L AY1 V
called K AO1 L D
exceeded IH K S IY1 D IH D
expected IH K S P EH1 K T IH D
forgot F ER G AA1 T
gate G EY1 T
growth G R OW1 TH
home HH OW1 M
its IH T S
lid L IH1 D
long L AO1 NG
medal M EH1 D AH L
more M AO1 R
problem P R AA1 B L AH M
quota K W OW1 T AH
reactor R IY AE1 K T ER
receive R IH S IY1 V
resting R EH1 S T IH NG
same S EY1 M
say S EY1
seven S EH1 V AH N
six S IH1 K S
something S AH1 M TH IH NG
still S T IH1 L
thanks TH AE1 NG K S
they DH EY
those DH OW1 Z
three TH R IY1
walking W AO1 K IH NG
week W IY1 K
new N UW1
check CH EH1 K
missing M IH1 S IH NG
that DH AE T
a AH
about AH B AW1 T
accordingly AH K AO1 R D IH NG L IY
acid AE1 S IH D
after AE1 F T ER
afternoon AE F T ER N UW1 N
again AH G EH1 N
all AO1 L
already AO L R EH1 D IY
also AO1 L S OW
and AE N D
answer AE1 N S ER
answers AE1 N S ER Z
approved AH P R UW1 V D
are AA R
ash AE1 SH
ask AE1 S K
asked AE1 S K T
at AE T
attendance AH T EH1 N D AH N S
auto AO1 T OW
available AH V EY1 L AH B AH L
back B AE1 K
be B IY
beach B IY1 CH
bed B EH1 D
bedtime B EH1 D T AY M
been B IH N
belongs B IH L AO1 NG Z
better B EH1 T ER
bites B AY1 T S
both B OW1 TH
brains B R EY1 N Z
bread B R EH1 D
broken B R OW1 K AH N
brought B R AO1 T
building B IH1 L D IH NG
bus B AH1 S
but B AH T
by B AY
car K AA1 R
caring K EH1 R IH NG
census S EH1 N S AH S
change CH EY1 N JH
changed CH EY1 N JH D
checked CH EH1 K T
citizens S IH1 T IH Z AH N Z
cleans K L IY1 N Z
clock K L AA1 K
coin K OY1 N
collective K AH L EH1 K T IH V
colours K AH1 L ER Z
comfort K AH1 M F ER T
committee K AH M IH1 T IY
completed K AH M P L IY1 T IH D
compulsory K AH M P AH1 L S ER IY
comrade K AA1 M R AE D
comrades K AA1 M R AE D Z
contest K AA1 N T EH S T
correct K ER EH1 K T
day D EY1
dead D EH1 D
death D EH1 TH
dedicated D EH1 D IH K EY T IH D
did D IH1 D
do D UW
doctor D AA1 K T ER
does D AH1 Z
dog D AO1 G
door D AO1 R
dream D R IY1 M
eat IY1 T
eleven IH L EH1 V AH N
engine EH1 N JH IH N
enjoy EH N JH OY1
equal IY1 K W AH L
everyone EH1 V R IY W AH N
expanded IH K S P AE1 N D IH D
explode IH K S P L OW1 D
file F AY1 L
fill F IH1 L
first F ER1 S T
fish F IH1 SH
five F AY1 V
following F AA1 L OW IH NG
foot F UH1 T
for F AO R
form F AO1 R M
forty F AO1 R T IY
found F AW1 N D
four F AO1 R
free F R IY1
give G IH1 V
glow G L OW1
go G OW1
good G UH1 D
green G R IY1 N
guess G EH1 S
half HH AE1 F
hand HH AE1 N D
hands HH AE1 N D Z
has HH AE Z
hats HH AE1 T S
have HH AE V
he HH IY
heads HH EH1 D Z
hear HH IY1 R
hiding HH AY1 D IH NG
his HH IH Z
hoarder HH AO1 R D ER
hour's AW1 ER Z
how HH AW1
i AY
if IH F
in IH N
inside IH N S AY1 D
iodine AY1 AH D AY N
is IH Z
it IH T
it's IH T S
kindly K AY1 N D L IY
lamps L AE1 M P S
last L AE1 S T
lata L AA1 T AH
late L EY1 T
left L EH1 F T
legs L EH1 G Z
let L EH1 T
level L EH1 V AH L
life L AY1 F
lift L IH1 F T
light L AY1 T
listening L IH1 S AH N IH NG
longer L AO1 NG G ER
lost L AO1 S T
lunch L AH1 N CH
machine M AH SH IY1 N
many M EH1 N IY
math M AE1 TH
matters M AE1 T ER Z
mattress M AE1 T R IH S
may M EY1
me M IY1
mean M IY1 N
meat M IY1 T
memory M EH1 M ER IY
mine M AY1 N
ministry M IH1 N IH S T R IY
miss M IH1 S
money M AH1 N IY
morning M AO1 R N IH NG
mostly M OW1 S T L IY
my M AY
names N EY1 M Z
near N IY1 R
neighbour N EY1 B ER
news N UW1 Z
next N EH1 K S T
night N AY1 T
nine N AY1 N
no N OW1
nobody N OW1 B AH D IY
noise N OY1 Z
none N AH1 N
normal N AO1 R M AH L
not N AA1 T
now N AW1
of AH V
on AA N
one W AH1 N
only OW1 N L IY
open OW1 P AH N
opinion AH P IH1 N Y AH N
or AO R
other AH1 DH ER
our AW1 ER
ours AW1 ER Z
out AW1 T
paper P EY1 P ER
party P AA1 R T IY
patience P EY1 SH AH N S
pay P EY1
pension P EH1 N SH AH N
people P IY1 P AH L
people's P IY1 P AH L Z
percent P ER S EH1 N T
pharmacy F AA1 R M AH S IY
plan P L AE1 N
plant P L AE1 N T
please P L IY1 Z
pocket P AA1 K IH T
potatoes P AH T EY1 T OW Z
production P R AH D AH1 K SH AH N
productivity P R AA D AH K T IH1 V IH T IY
promoted P R AH M OW1 T IH D
property P R AA1 P ER T IY
provided P R AH V AY1 D IH D
pueblo P W EH1 B L OW
queue K Y UW1
radiation R EY D IY EY1 SH AH N
radio R EY1 D IY OW
rain R EY1 N
reached R IY1 CH T
reason R IY1 Z AH N
receipt R IH S IY1 T
remembers R IH M EH1 M B ER Z
remind R IH M AY1 N D
reminder R IH M AY1 N D ER
reminds R IH M AY1 N D Z
road R OW1 D
rose R OW1 Z
run R AH1 N
sand S AE1 N D
saves S EY1 V Z
saw S AO1
scratching S K R AE1 CH IH NG
secrets S IY1 K R IH T S
see S IY1
set S EH1 T
sharing SH EH1 R IH NG
shoes SH UW1 Z
shortage SH AO1 R T IH JH
side S AY1 D
silence S AY1 L AH N S
simply S IH1 M P L IY
since S IH1 N S
skipped S K IH1 P T
snow S N OW1
so S OW1
some S AH1 M
song S AO1 NG
soup S UW1 P
spare S P EH1 R
square S K W EH1 R
stand S T AE1 N D
station S T EY1 SH AH N
street S T R IY1 T
surplus S ER1 P L AH S
tablets T AE1 B L IH T S
takes T EY1 K S
tax T AE1 K S
taxed T AE1 K S T
than DH AE N
that's DH AE1 T S
the DH AH
theft TH EH1 F T
them DH EH M
then DH EH1 N
there DH EH R
this DH IH1 S
time T AY1 M
to T UW
today's T AH D EY1 Z
toilet T OY1 L IH T
tomorrow T AH M AA1 R OW
tonight T AH N AY1 T
too T UW1
touch T AH1 CH
town T AW1 N
truth T R UW1 TH
tuesday T UW1 Z D EY
twelve T W EH1 L V
twice T W AY1 S
two T UW1
unanimity Y UW N AH N IH1 M IH T IY
us AH1 S
use Y UW1 Z
valid V AE1 L IH D
very V EH1 R IY
visible V IH1 Z AH B AH L
vodka V AA1 D K AH
waiting W EY1 T IH NG
wallet W AA1 L IH T
warm W AO1 R M
warning W AO1 R N IH NG
was W AH Z
water W AO1 T ER
we W IY1
weather W EH1 DH ER
week's W IY1 K S
what W AH1 T
who HH UW1
will W IH L
winner W IH1 N ER
with W IH DH
word W ER1 D
work W ER1 K
worker W ER1 K ER
wound W UW1 N D
year Y IY1 R
years Y IY1 R Z
yesterday's Y EH1 S T ER D EY Z
you Y UW1
your Y AO R
citizen S IH1 T IH Z AH N
works W ER1 K S
factory F AE1 K T ER IY
country K AH1 N T R IY
wish W IH1 SH
conscience K AA1 N SH AH N S
""".strip().splitlines())

# Vocales: F1 F2 F3 y duración en ms (los diptongos, principio y fin)
VOC = {
    "AA": (730, 1120, 2440, 150), "AE": (680, 1700, 2420, 150), "AH": (600, 1200, 2400, 85), "AO": (570, 860, 2410, 150),
    "EH": (540, 1820, 2480, 115), "ER": (480, 1330, 1680, 130), "IH": (400, 1960, 2550, 85), "IY": (280, 2260, 3000, 120),
    "UH": (440, 1040, 2240, 95), "UW": (310, 890, 2240, 130),
}
DIP = {"AW": ("AA", "UH", 190), "AY": ("AA", "IY", 180), "EY": ("EH", "IY", 160), "OW": ("AO", "UW", 160), "OY": ("AO", "IY", 200)}
# Consonantes: (F1,F2,F3), ms, voz, aire, roce, centro del roce, ancho del roce
CON = {
    "M": ((260, 1000, 2200), 75, .5, 0, 0, 0, 0), "N": ((260, 1650, 2600), 65, .5, 0, 0, 0, 0), "NG": ((260, 2100, 2700), 80, .5, 0, 0, 0, 0),
    "L": ((340, 1050, 2800), 65, .65, 0, 0, 0, 0), "R": ((340, 1150, 1600), 70, .65, 0, 0, 0, 0),
    "W": ((290, 660, 2200), 65, .6, 0, 0, 0, 0), "Y": ((270, 2250, 3000), 60, .6, 0, 0, 0, 0),
    "HH": ((520, 1450, 2450), 65, 0, .55, 0, 0, 0),
    "S": ((330, 1600, 2600), 105, 0, 0, .55, 5800, 1800), "Z": ((300, 1600, 2600), 75, .4, 0, .3, 5600, 1800),
    "SH": ((330, 1800, 2600), 110, 0, 0, .7, 2900, 1100), "F": ((330, 1100, 2300), 95, 0, 0, .22, 5000, 5000),
    "V": ((290, 1100, 2300), 60, .45, 0, .1, 4500, 5000), "TH": ((330, 1400, 2500), 90, 0, 0, .2, 5500, 4500),
    "DH": ((290, 1400, 2500), 45, .5, 0, .07, 5500, 4500),
    # oclusivas: cierre y golpe aparte
    "P": ((300, 900, 2200), 0, 0, 0, .35, 900, 900), "T": ((300, 1750, 2650), 0, 0, 0, .6, 4500, 2200), "K": ((300, 1900, 2400), 0, 0, 0, .55, 2000, 900),
    "B": ((260, 900, 2200), 0, 1, 0, .2, 800, 900), "D": ((260, 1750, 2650), 0, 1, 0, .3, 4000, 2200), "G": ((260, 1900, 2400), 0, 1, 0, .3, 1900, 900),
    "CH": ((330, 1800, 2600), 0, 0, 0, .7, 3000, 1200), "JH": ((300, 1800, 2600), 0, 1, 0, .4, 3000, 1200),
}
MUDAS = {"P", "T", "K", "B", "D", "G", "CH", "JH"}


@njit(cache=True)
def _sintetizar(P, f0, ronco, aire_voz, semilla, HZ, paso):
    np.random.seed(semilla)
    n = P.shape[0] * paso
    y = np.zeros(n)
    est = np.zeros((6, 2))
    ef = np.zeros(2)
    fase, ciclo, tem, amp = 0.0, 0, 1.0, 1.0
    antes = 0.0
    fijos = (3500.0, 4500.0)
    for i in range(n):
        k = i // paso
        u = (i % paso) / paso
        k2 = min(k + 1, P.shape[0] - 1)
        F = f0[k] * (1 - u) + f0[k2] * u
        fase += F * tem / HZ
        if fase >= 1.0:
            fase -= 1.0
            ciclo += 1
            tem = 1.0 + np.random.normal() * (0.005 + 0.022 * ronco)
            amp = 1.0 - (0.55 * ronco if ciclo % 2 else 0.0) + np.random.normal() * 0.12 * ronco
        # pulso glotal (Rosenberg) y su derivada
        if fase < 0.42:
            g = 0.5 * (1 - np.cos(np.pi * fase / 0.42))
        elif fase < 0.6:
            g = np.cos(np.pi / 2 * (fase - 0.42) / 0.18)
        else:
            g = 0.0
        d = (g - antes) * 9.0
        antes = g
        r = np.random.normal()
        av = P[k, 3] * (1 - u) + P[k2, 3] * u
        ah = P[k, 4] * (1 - u) + P[k2, 4] * u
        af = P[k, 5] * (1 - u) + P[k2, 5] * u
        x = d * av * amp + r * 0.055 * (ah + av * aire_voz * (0.4 + g))
        for j in range(5):
            if j < 3:
                fr = P[k, j] * (1 - u) + P[k2, j] * u
                bw = (70.0, 95.0, 150.0)[j] * (1 + 0.5 * ronco)
            else:
                fr, bw = fijos[j - 3], 260.0
            c = -np.exp(-2 * np.pi * bw / HZ)
            b = 2 * np.exp(-np.pi * bw / HZ) * np.cos(2 * np.pi * fr / HZ)
            s = (1 - b - c) * x + b * est[j, 0] + c * est[j, 1]
            est[j, 1] = est[j, 0]
            est[j, 0] = s
            x = s
        # roce: ruido por su propio resonador
        fr, bw = max(P[k, 6], 500.0), max(P[k, 7], 600.0)
        rz = np.exp(-np.pi * bw / HZ)
        b = 2 * rz * np.cos(2 * np.pi * min(fr, HZ * 0.45) / HZ)
        s = r * (1 - rz) + b * ef[0] - rz * rz * ef[1]
        ef[1] = ef[0]
        ef[0] = s
        y[i] = x + s * af * 0.2
    return y


def fonemas(texto):
    """[(fonema, acento, pausa_después_ms, final)]"""
    sale = []
    trozos = re.findall(r"[A-Za-z']+|[.,:?!]+", texto)
    for z in trozos:
        if not re.match(r"[A-Za-z']", z):
            sale.append(("_", 0, 330 if z[0] in ".!?" else 170, z[0]))
            continue
        p = z.lower().strip("'")
        if p not in FONEMAS:
            raise SystemExit("Falta en FONEMAS: " + p)
        for f in FONEMAS[p].split():
            sale.append((f.rstrip("012"), 1 if f[-1] == "1" else 0, 0, ""))
    return sale


def decir(texto, f0=112.0, vel=1.0, cuerpo=1.0, ronco=0.0, aire=0.12, semilla=1, melodia=1.0, arrastre=0.0):
    """Devuelve la voz. cuerpo < 1 = garganta más grande (formantes más bajos)."""
    azar = np.random.default_rng(semilla)
    lista = fonemas(texto)
    T, marcas = [], []  # objetivos: [F1 F2 F3 av ah af ff bf], duración en tramos, suavizado

    def pon(F, ms, av, ah=0.0, af=0.0, ff=4000, bf=2000, ac=0):
        n = max(1, int(round(ms / vel / 5.0)))
        for _ in range(n):
            T.append([F[0] * cuerpo, F[1] * cuerpo, F[2] * cuerpo, av, ah, af, ff * (0.5 + 0.5 * cuerpo), bf])
            marcas.append(ac)

    neutro = (500, 1500, 2500)
    pon(neutro, 40, 0)
    finales = []
    for i, (f, ac, pausa, signo) in enumerate(lista):
        sig = next((x[0] for x in lista[i + 1:] if x[0] in VOC or x[0] in DIP), "AH")
        if f == "_":
            finales.append((len(T), signo))
            pon(neutro, pausa * (1 + arrastre), 0)
        elif f in VOC:
            v = VOC[f]
            ult = i + 1 < len(lista) and (lista[i + 1][0] == "_" or (i + 2 < len(lista) and lista[i + 2][0] == "_"))
            pon(v[:3], v[3] * (1.18 if ac else 0.8) * (1.45 if ult else 1) * (1 + arrastre * azar.random()), 1.0 if ac else 0.8, 0, 0, ac=ac)
        elif f in DIP:
            a, b, ms = DIP[f]
            A, B = np.array(VOC[a][:3]), np.array(VOC[b][:3])
            ms *= (1.15 if ac else 0.85) * (1 + arrastre * azar.random())
            for k in range(6):
                q = np.clip((k - 1) / 4.0, 0, 1) * 0.85
                pon(A * (1 - q) + B * q, ms / 6, 1.0 if ac else 0.8, ac=ac)
        else:
            F, ms, av, ah, af, ff, bf = CON[f]
            if f in MUDAS:
                son = av > 0
                pon(F, 55 if not son else 45, 0.16 if son else 0)
                largo = {"CH": 75, "JH": 55}.get(f, 14 if son else 22)
                pon(F, largo, 0.25 if son else 0, 0, af, ff, bf)
                if not son and f != "CH" and i + 1 < len(lista) and lista[i + 1][0] in list(VOC) + list(DIP) + ["R", "L", "W", "Y"]:
                    v = VOC[DIP[sig][0]][:3] if sig in DIP else VOC[sig][:3]
                    pon(v, 32 if not (i and lista[i - 1][0] == "S") else 8, 0, 0.6)
            else:
                if f == "HH":
                    F = VOC[DIP[sig][0]][:3] if sig in DIP else VOC[sig][:3]
                pon(F, ms, av, ah, af, ff, bf)
    pon(neutro, 90, 0)
    P = np.array(T, float)
    nuc = np.hanning(11)
    nuc /= nuc.sum()
    for c in range(3):
        P[:, c] = np.convolve(np.pad(P[:, c], 5, "edge"), nuc, "valid")
    chico = np.array([.25, .5, .25])
    for c in (3, 4, 5):
        P[:, c] = np.convolve(np.pad(P[:, c], 1, "edge"), chico, "valid")
    # Entonación: baja a lo largo de cada frase, sube en los acentos; la pregunta acaba arriba
    n = len(P)
    f = np.full(n, float(f0))
    ini = 0
    for fin, signo in finales + [(n, ".")]:
        if fin > ini:
            u = np.linspace(0, 1, fin - ini)
            c = 1.12 - 0.24 * u * melodia
            if signo == "?":
                c = c + np.clip(u - 0.7, 0, 1) * 1.6
            if signo == "!":
                c = c * 1.12
            f[ini:fin] *= c
        ini = fin
    f *= 1 + 0.16 * melodia * np.convolve(np.array(marcas, float), np.hanning(25) / np.hanning(25).sum(), "same")
    f *= 1 + 0.012 * np.convolve(azar.standard_normal(n), np.ones(12) / 3.5, "same")
    y = _sintetizar(P, f, ronco, aire, semilla, HZ, PASO)
    # compresor: iguala las vocales (la síntesis en cascada deja unas mucho más fuertes que otras) y aclara
    y = y + 5.0 * np.concatenate([[0], np.diff(y)])
    env = np.sqrt(np.convolve(y * y, np.hanning(700) / 350, "same")) + 1e-6
    y = y / np.maximum(env, env.max() * 0.1) ** 0.65
    return y / (np.abs(y).max() + 1e-9)


def banda(x, a, b, orden=2):
    return sosfilt(butter(orden, [a, b], "band", fs=HZ, output="sos"), x)


def nivel(x, rms=0.16, tope=0.89):
    con = np.abs(x) > 0.02
    x = x * rms / (np.sqrt(np.mean(x[con] ** 2)) + 1e-9)
    return np.tanh(x / tope) * tope


def radio_vieja(y, semilla):
    a = np.random.default_rng(semilla)
    y = np.concatenate([np.zeros(int(HZ * .12)), y, np.zeros(int(HZ * .2))])
    y = banda(y, 260, 3900)
    y = np.tanh(y / (np.abs(y).max()) * 3.2)
    y += banda(a.standard_normal(len(y)), 700, 5000) * 0.035
    return nivel(banda(y, 200, 4600))


def guardar(ruta, y):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    y = np.asarray(y, np.float32)
    with soundfile.SoundFile(ruta, "w", HZ, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(y), 8192):
            f.write(y[i:i + 8192])


def leer(archivo):
    s = open(os.path.join(RAIZ, "datos", archivo), encoding="utf-8").read()
    return re.findall(r'"id": "(\w+)", "texto": "([^"]+)"', s)


TONOS = [  # f0, velocidad, cuerpo, ronquera, aire: flaco, gordo, vieja seca, y el verde
    dict(f0=104, vel=0.86, cuerpo=0.97, ronco=0.4, aire=0.3), dict(f0=78, vel=0.76, cuerpo=0.87, ronco=0.5, aire=0.25),
    dict(f0=150, vel=0.82, cuerpo=1.08, ronco=0.45, aire=0.5), dict(f0=56, vel=0.7, cuerpo=0.8, ronco=0.65, aire=0.35)]


def zombi(texto, tono, semilla):
    y = decir(texto, semilla=semilla, melodia=0.8, arrastre=0.35, **TONOS[tono])
    a = np.random.default_rng(semilla)
    n = len(y)
    env = np.convolve(np.abs(y), np.ones(600) / 600, "same")
    env /= env.max()
    # gruñido: un temblor de garganta al azar y un ronquido por debajo
    tiem = np.arange(n) / HZ
    tem = 1 - 0.35 * (0.5 + 0.5 * np.sin(2 * np.pi * (27 + 6 * np.sin(tiem * 3)) * tiem))
    ronq = banda(a.standard_normal(n), 90, 700) * env
    y = y * tem + ronq / (np.abs(ronq).max() + 1e-9) * (0.08 if tono < 3 else 0.14)
    y = np.tanh(y * (1.8 if tono < 3 else 2.6))
    cola = np.zeros(int(HZ * 0.12))
    y = np.concatenate([y, cola])
    eco = int(HZ * 0.013)
    y[eco:] += y[:-eco] * 0.25
    return nivel(banda(y, 85, 5200, 1), 0.2)


if __name__ == "__main__":
    if sys.argv[1] == "radio":
        solo = sys.argv[2:]   # (con ids detrás, solo esas voces)
        for k, (i, tx) in enumerate(leer("radio.gd")):
            if solo and i not in solo:
                continue
            mujer = k % 3 == 2  # dos locutores que se turnan
            y = decir(tx, 178 if mujer else 108, 0.94, 1.14 if mujer else 1.0, 0.03, 0.12, 40 + k, 1.25)
            guardar(os.path.join(RAIZ, "assets/audio/radio/voz", i + ".ogg"), radio_vieja(y, k))
    else:
        for k, (i, tx) in enumerate(leer("limosna.gd")):
            for tono in range(4):
                guardar(os.path.join(RAIZ, "assets/audio/limosna", "%s_%d.ogg" % (i, tono + 1)), zombi(tx, tono, 100 + k * 7 + tono))
