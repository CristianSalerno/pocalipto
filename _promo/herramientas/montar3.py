# Monta el reel v3 (vertical 1080x1920, 30 fps): lluvia ácida, radiación, mutantes, obra y búnker.
# Uso: python3 montar3.py todo  |  python3 montar3.py foto ESCENA FOTOGRAMA
import subprocess, sys, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageChops

W, H, FPS = 1080, 1920, 30
C = '/home/claude/promo/clips/'
OUT = '/home/claude/promo/out3/'
os.makedirs(OUT, exist_ok=True)
FUENTE = '/home/claude/proyecto/assets/fuentes/Bangers.ttf'
_fuentes = {}
def fuente(t):
    if t not in _fuentes:
        _fuentes[t] = ImageFont.truetype(FUENTE, t)
    return _fuentes[t]

BEAT = 0.6  # 100 pulsaciones por minuto

_marcos = {}
def marco(clip, i):
    if clip not in _marcos:
        _marcos[clip] = sorted(f for f in os.listdir(C + clip) if f.endswith('.png'))
    fs = _marcos[clip]
    return Image.open(C + clip + '/' + fs[max(0, min(i, len(fs) - 1))]).convert('RGB')

def cubrir(img, zoom=1.0, dx=0.0, dy=0.0):
    w, h = img.size
    s = max(W / w, H / h) * zoom
    img = img.resize((int(w * s) + 1, int(h * s) + 1), Image.BICUBIC)
    x = (img.width - W) / 2 + dx * (img.width - W) / 2
    y = (img.height - H) / 2 + dy * (img.height - H) / 2
    return img.crop((int(x), int(y), int(x) + W, int(y) + H))

_vig = None
def acabado(img, verde=0.0, aberracion=0, grano=True, k=0):
    """Viñeta, gradación de color (sombras frías, luces cálidas), tinte verde, aberración y grano."""
    global _vig
    if _vig is None:
        yy, xx = np.mgrid[0:H, 0:W]
        _vig = np.clip(1 - 0.62 * (((xx - W / 2) / (W * 0.8)) ** 2 + ((yy - H / 2) / (H * 0.72)) ** 2), 0.28, 1)[:, :, None]
    img = img.filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=2))
    a = np.asarray(img).astype(np.float32) / 255.0
    lum = a.mean(axis=2, keepdims=True)
    # sombras hacia azul verdoso, luces hacia naranja
    a = a + (0.5 - lum) * np.array([-0.03, 0.0, 0.04]) * 1.2 + (lum - 0.5) * np.array([0.05, 0.015, -0.04])
    a = (a - 0.5) * 1.08 + 0.5  # contraste
    if verde > 0:
        a = a * (1 - 0.35 * verde) + (a * np.array([0.6, 1.15, 0.45])) * 0.35 * verde
    a = a * _vig
    if aberracion:
        r = np.roll(a[:, :, 0], aberracion, axis=1)
        b = np.roll(a[:, :, 2], -aberracion, axis=1)
        a = np.stack([r, a[:, :, 1], b], 2)
    if grano:
        rng = np.random.default_rng(k)
        a = a + rng.normal(0, 0.018, (H // 2, W // 2, 1)).repeat(2, 0).repeat(2, 1)
    return Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8))

def texto(img, lineas, y, tam, a=1.0, color=(255, 236, 200), sube=0.0, brillo=None):
    if a <= 0: return img
    capa = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    f = fuente(tam)
    yy = y + (1 - a) * 50 * sube
    for l in lineas:
        w = d.textlength(l, font=f)
        x = (W - w) / 2
        for ox, oy in [(-5, 0), (5, 0), (0, -5), (0, 6), (-4, -4), (4, 4), (4, -4), (-4, 4), (8, 9)]:
            d.text((x + ox, yy + oy), l, font=f, fill=(12, 10, 8, int(255 * a)))
        d.text((x, yy), l, font=f, fill=color + (int(255 * a),))
        yy += tam * 1.02
    if brillo:
        halo = capa.filter(ImageFilter.GaussianBlur(18))
        halo_arr = np.asarray(halo).astype(np.float32)
        halo_arr[:, :, :3] = brillo
        halo = Image.fromarray(halo_arr.clip(0, 255).astype(np.uint8))
        img = Image.alpha_composite(img.convert('RGBA'), halo)
    return Image.alpha_composite(img.convert('RGBA'), capa).convert('RGB')

def fundido(t, dur, entra=0.2, sale=0.2):
    return max(0.0, min(1.0, t / entra if entra else 1, (dur - t) / sale if sale else 1))

def golpe_entrada(t):
    """Al empezar cada plano: destello blanco corto y un pequeño zoom que se asienta."""
    flash = max(0.0, 1 - t / 0.12)
    zoom = 1.0 + 0.06 * max(0.0, 1 - t / 0.35) ** 2
    return flash, zoom

def escena_juego(clip, desde, dur, letras, tam=128, y=240, zoom0=1.0, zoom1=1.07, sub=None, verde=0.0, brillo=1.0,
                 destello=True, color=(255, 236, 200), glitch=False, inserto=None):
    def f(k):
        t = k / FPS
        flash, punch = golpe_entrada(t) if destello else (0, 1)
        z = (zoom0 + (zoom1 - zoom0) * t / dur) * punch
        src = marco(clip, desde + k)
        img = cubrir(src, z)
        if brillo != 1.0: img = ImageEnhance.Brightness(img).enhance(brillo)
        ab = 0
        if glitch and (k % 23 in (0, 1) or t < 0.1):
            ab = 9
            img = _cortes(img, k)
        img = acabado(img, verde, ab, k=k)
        if inserto:
            img = inserto(img, src, t)
        a = fundido(t - 0.1, dur - 0.1, 0.18, 0.22)
        img = texto(img, letras, y, tam, a, color=color, sube=1, brillo=(90, 255, 60) if verde > 0.3 else None)
        if sub: img = texto(img, sub, y + tam * len(letras) + 22, 58, a, color=(235, 235, 235), sube=1)
        if flash > 0: img = Image.blend(img, Image.new('RGB', img.size, (255, 255, 255)), flash * 0.8)
        return img
    return f, dur

def _cortes(img, k):
    """Glitch: bandas horizontales desplazadas."""
    r = random.Random(k)
    a = np.asarray(img).copy()
    for _ in range(5):
        y = r.randrange(0, H - 80); h = r.randrange(10, 70); dx = r.randrange(-40, 40)
        a[y:y + h] = np.roll(a[y:y + h], dx, axis=1)
    return Image.fromarray(a)

def inserto_geiger(img, src, t):
    """El medidor Geiger del HUD, en grande en medio de la pantalla."""
    # En el clip vertical (720x1280) el medidor ocupa x 276..498, y 104..166
    caja = src.crop((272, 100, 502, 170)).resize((230 * 4, 70 * 4), Image.NEAREST if False else Image.LANCZOS)
    a = min(1.0, t / 0.25)
    s = 0.85 + 0.15 * a
    caja = caja.resize((int(caja.width * s), int(caja.height * s)), Image.LANCZOS)
    marco_i = Image.new('RGB', (caja.width + 16, caja.height + 16), (130, 255, 80))
    marco_i.paste(caja, (8, 8))
    out = img.copy()
    out.paste(marco_i, ((W - marco_i.width) // 2, 1180))
    return out

def escena_intro(dur):
    def f(k):
        t = k / FPS
        img = Image.new('RGB', (W, H), (6, 5, 5))
        img = texto(img, ['DAY 1'], 720, 140, fundido(t - 0.1, dur - 0.1, 0.3, 0.2), color=(240, 230, 210), sube=1)
        img = texto(img, ['SINCE THE WORLD', 'WENT TO HELL.'], 900, 88, fundido(t - 0.8, dur - 0.8, 0.3, 0.2), color=(230, 75, 50), sube=1)
        return acabado(img, grano=True, k=k)
    return f, dur

def escena_titulo(dur):
    def f(k):
        t = k / FPS
        fondo_base = marco('zona', 120) if os.path.isdir(C + 'zona') else marco('noche', 100)
        img = cubrir(fondo_base, 1.25 + 0.05 * t / dur).filter(ImageFilter.GaussianBlur(14))
        img = ImageEnhance.Brightness(img).enhance(0.32)
        flash = max(0.0, 1 - t / 0.15)
        img = acabado(img, 0.4, k=k)
        a = fundido(t, dur, 0.15, 0.01)
        s = 1.0 + 0.18 * (1 - min(1, t / 0.4)) ** 3
        jit = (random.Random(k).randint(-4, 4) if t < 0.5 else 0)
        img = texto(img, ['POCALIPTO'], 700 - (s - 1) * 300 + jit, int(240 * s), a, color=(235, 70, 45), brillo=(255, 90, 40))
        img = texto(img, ['SURVIVE. BUILD. DIG DEEP.'], 980, 62, fundido(t - 0.5, dur - 0.5, 0.3, 0.01), color=(240, 230, 210))
        img = texto(img, ['COMING SOON ON STEAM'], 1420, 78, fundido(t - 1.0, dur - 1.0, 0.3, 0.01), color=(255, 205, 90))
        img = texto(img, ['WISHLIST NOW'], 1530, 60, fundido(t - 1.5, dur - 1.5, 0.3, 0.01), color=(140, 255, 90))
        if flash > 0: img = Image.blend(img, Image.new('RGB', img.size, (255, 255, 255)), flash)
        return img
    return f, dur

B = BEAT
ESCENAS = [
    ('a_intro', escena_intro(4 * B)),
    ('b_mundo', escena_juego('bici_tp', 30, 4 * B, ['A 10 × 10 KM', 'OPEN WORLD'], 120, 250, 1.0, 1.08, destello=False)),
    ('c_explorar', escena_juego('gasolinera', 10, 4 * B, ['EXPLORE', 'AND LOOT'], 130, 240)),
    ('d_noche', escena_juego('noche', 40, 4 * B, ['SURVIVE', 'THE NIGHT'], 130, 220)),
    ('e_acida', escena_juego('acida', 3, 5 * B, ['ACID RAIN'], 150, 230, 1.0, 1.08, sub=['IT BURNS. FIND SHELTER.'], verde=0.5, glitch=True, color=(150, 255, 90))),
    ('f_geiger', escena_juego('geiger', 40, 4 * B, ['WATCH THE', 'GEIGER COUNTER'], 110, 230, 1.0, 1.05, verde=0.35, inserto=inserto_geiger)),
    ('g_zona', escena_juego('zona', 15, 4 * B, ['RADIOACTIVE', 'ZONES'], 130, 230, 1.0, 1.06, verde=0.55, glitch=True, color=(150, 255, 90))),
    ('h_mutante', escena_juego('mutante', 28, 5 * B, ['MUTANTS'], 160, 220, 1.0, 1.1, sub=['THEY GLOW. THEY HIT HARDER.'], verde=0.4, glitch=True, color=(150, 255, 90))),
    ('i_plano', escena_juego('obra', 6, 3 * B, ['PLAN IT', 'FROM ABOVE'], 125, 1380, 1.0, 1.0)),
    ('j_obra', escena_juego('obra', 64, 3 * B, ['BUILD IT ALL', 'AT ONCE'], 125, 1380, 1.0, 1.04)),
    ('k_bunker', escena_juego('bunker3', 5, 5 * B, ['A CONCRETE', 'BUNKER'], 130, 230, 1.0, 1.06, sub=['12 METERS UNDERGROUND'])),
    ('l_coche', escena_juego('coche', 25, 4 * B, ['ARMOR YOUR CAR'], 120, 250, 1.12, 1.0)),
    ('m_titulo', escena_titulo(7 * B)),
]

def cortes():
    t, lista = 0.0, []
    for nombre, (f, dur) in ESCENAS:
        lista.append(round(t, 3)); t += dur
    return lista, t

def render(nombre, f, dur):
    n = int(round(dur * FPS))
    tmp = OUT + nombre + '.tmp.mp4'
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
        '-c:v', 'libx264', '-crf', '18', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', tmp], stdin=subprocess.PIPE)
    for k in range(n):
        p.stdin.write(f(k).tobytes())
    p.stdin.close()
    if p.wait() == 0:
        os.replace(tmp, OUT + nombre + '.mp4')

if __name__ == '__main__':
    if sys.argv[1] == 'foto':
        nombre, k = sys.argv[2], int(sys.argv[3])
        dict(ESCENAS)[nombre][0](k).resize((540, 960)).save(f'/tmp/foto_{nombre}.png')
    elif sys.argv[1] == 'cortes':
        print(cortes())
    else:
        nombres = sys.argv[2:] if len(sys.argv) > 2 else [n for n, _ in ESCENAS]
        for nombre, (f, dur) in ESCENAS:
            if nombre in nombres:
                render(nombre, f, dur)
                print('hecha', nombre, flush=True)
