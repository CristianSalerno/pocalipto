# Monta el reel vertical (1080x1920, 30 fps) a partir de las capturas del juego.
import subprocess, sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
W, H, FPS = 1080, 1920, 30
C = '/home/claude/promo/clips/'
FUENTE = '/home/claude/proyecto/assets/fuentes/Bangers.ttf'

def fuente(t): return ImageFont.truetype(FUENTE, t)

def cubrir(img, zoom=1.0, dx=0.0, dy=0.0):
    """Escala la imagen para llenar 1080x1920 (con zoom y desplazamiento)."""
    w, h = img.size
    s = max(W / w, H / h) * zoom
    img = img.resize((int(w * s) + 1, int(h * s) + 1), Image.BICUBIC)
    x = (img.width - W) / 2 + dx * (img.width - W) / 2
    y = (img.height - H) / 2 + dy * (img.height - H) / 2
    return img.crop((int(x), int(y), int(x) + W, int(y) + H))

def con_fondo(img, ancho=1000):
    """Imagen apaisada en el centro, con fondo borroso de ella misma."""
    fondo = cubrir(img, 1.0).filter(ImageFilter.GaussianBlur(30))
    fondo = ImageEnhance.Brightness(fondo).enhance(0.45)
    s = ancho / img.width
    p = img.resize((ancho, int(img.height * s)), Image.LANCZOS)
    fondo.paste(p, ((W - ancho) // 2, (H - p.height) // 2))
    return fondo

def texto(img, lineas, y, tam, a=1.0, color=(255, 236, 200), sube=0.0, centro=True):
    if a <= 0: return img
    capa = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    f = fuente(tam)
    yy = y + (1 - a) * 40 * sube
    for l in lineas:
        w = d.textlength(l, font=f)
        x = (W - w) / 2
        for ox, oy in [(-5, 0), (5, 0), (0, -5), (0, 6), (-4, -4), (4, 4), (4, -4), (-4, 4), (7, 8)]:
            d.text((x + ox, yy + oy), l, font=f, fill=(12, 10, 8, int(255 * a)))
        d.text((x, yy), l, font=f, fill=color + (int(255 * a),))
        yy += tam * 1.02
    return Image.alpha_composite(img.convert('RGBA'), capa).convert('RGB')

def fundido(t, dur, entra=0.25, sale=0.25):
    return max(0.0, min(1.0, t / entra if entra else 1, (dur - t) / sale if sale else 1))

def franjas(img, a=1.0):
    """Barras de cine arriba y abajo + viñeteado."""
    arr = np.asarray(img).astype(np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    v = 1 - 0.55 * (((xx - W / 2) / (W * 0.75)) ** 2 + ((yy - H / 2) / (H * 0.7)) ** 2)
    arr *= np.clip(v, 0.35, 1)[:, :, None]
    return Image.fromarray(arr.clip(0, 255).astype(np.uint8))

VIGNETA = None
def vineta(img):
    global VIGNETA
    if VIGNETA is None:
        yy, xx = np.mgrid[0:H, 0:W]
        VIGNETA = np.clip(1 - 0.6 * (((xx - W / 2) / (W * 0.8)) ** 2 + ((yy - H / 2) / (H * 0.75)) ** 2), 0.3, 1)[:, :, None]
    return Image.fromarray((np.asarray(img).astype(np.float32) * VIGNETA).clip(0, 255).astype(np.uint8))

def marco(clip, i, total, apaisado=False):
    fs = sorted(f for f in os.listdir(C + clip) if f.endswith('.png'))
    return Image.open(C + clip + '/' + fs[min(i, len(fs) - 1)]).convert('RGB')

def escena_juego(clip, desde, dur, letras, tam=118, y=230, zoom0=1.0, zoom1=1.08, apaisado=False, sub=None, entero=False, brillo=1.0):
    def f(k):
        t = k / FPS
        img = marco(clip, desde + k, 0)
        img = con_fondo(img if entero else img.crop((90, 70, 1190, 660)), 1060) if apaisado else cubrir(img, zoom0 + (zoom1 - zoom0) * t / dur)
        if brillo != 1.0: img = ImageEnhance.Brightness(img).enhance(brillo)
        img = vineta(img)
        a = fundido(t - 0.15, dur - 0.15, 0.25, 0.3)
        img = texto(img, letras, y, tam, a, sube=1)
        if sub: img = texto(img, sub, y + tam * len(letras) + 20, 56, a, color=(235, 235, 235), sube=1)
        return img
    return f, dur

def escena_titulo(dur):
    fondo_base = marco('granja', 60, 0)
    def f(k):
        t = k / FPS
        img = cubrir(fondo_base, 1.25 + 0.05 * t / dur).filter(ImageFilter.GaussianBlur(14))
        img = ImageEnhance.Brightness(img).enhance(0.35)
        img = vineta(img)
        a = fundido(t, dur, 0.3, 0.01)
        s = 1.0 + 0.12 * (1 - min(1, t / 0.5)) ** 3
        img = texto(img, ['POCALIPTO'], 760 - (s - 1) * 300, int(230 * s), a, color=(235, 70, 45))
        img = texto(img, ['A SURVIVAL GAME'], 1010, 60, fundido(t - 0.5, dur - 0.5, 0.3, 0.01), color=(240, 230, 210))
        img = texto(img, ['COMING SOON ON STEAM'], 1460, 72, fundido(t - 1.1, dur - 1.1, 0.3, 0.01), color=(255, 205, 90))
        return img
    return f, dur

def escena_intro(dur):
    def f(k):
        t = k / FPS
        img = Image.new('RGB', (W, H), (6, 5, 5))
        img = texto(img, ['DAY 1'], 740, 130, fundido(t - 0.1, dur - 0.1, 0.3, 0.2), color=(240, 230, 210), sube=1)
        img = texto(img, ['SINCE THE WORLD', 'WENT TO HELL.'], 900, 82, fundido(t - 0.9, dur - 0.9, 0.3, 0.2), color=(230, 75, 50), sube=1)
        return img
    return f, dur

ESCENAS = {
    'a_intro': escena_intro(2.4),
    'b_explorar': escena_juego('explorar', 20, 3.0, ['A 10 × 10 KM', 'OPEN WORLD'], 120, 250, apaisado=True, entero=True),
    'c_granja': escena_juego('granja', 10, 2.6, ['EXPLORE', 'AND LOOT'], 130, 230, 1.0, 1.06),
    'd_talar': escena_juego('talar', 10, 2.4, ['CHOP, CRAFT', 'AND BUILD'], 115, 230, 1.0, 1.1),
    'e_base': escena_juego('base', 26, 3.2, ['BUILD', 'YOUR BASE'], 130, 1330, 1.0, 1.05, sub=['WALLS · DOORS · SPIKES · FIRE'], brillo=1.35),
    'f_noche': escena_juego('noche', 30, 3.0, ['SURVIVE', 'THE NIGHT'], 130, 210, 1.0, 1.06),
    'g_bunker': escena_juego('bunker', 10, 3.0, ['DIG YOUR OWN', 'BUNKER'], 120, 220, 1.0, 1.06, sub=['12 METERS UNDERGROUND']),
    'h_coche': escena_juego('coche', 25, 2.8, ['ARMOR YOUR CAR'], 120, 250, 1.12, 1.0, sub=['MAD MAX STYLE']),
    'k_titulo': escena_titulo(4.0),
}

def render(nombre):
    f, dur = ESCENAS[nombre]
    n = int(round(dur * FPS))
    tmp = f'/home/claude/promo/out/{nombre}.tmp.mp4'
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
        '-c:v', 'libx264', '-crf', '19', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', tmp], stdin=subprocess.PIPE)
    for k in range(n):
        p.stdin.write(f(k).tobytes())
    p.stdin.close()
    if p.wait() == 0:
        os.replace(tmp, f'/home/claude/promo/out/{nombre}.mp4')

if __name__ == '__main__':
    if sys.argv[1] == 'foto':
        nombre, k = sys.argv[2], int(sys.argv[3])
        ESCENAS[nombre][0](k).resize((540, 960)).save(f'/tmp/foto_{nombre}.png')
    else:
        for nombre in sys.argv[1:]:
            render(nombre)
