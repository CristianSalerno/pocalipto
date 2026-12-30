#!/usr/bin/env python3
"""Dibuja los logos truchos de los 36 vehículos.

Todo sale de aquí: formas propias y las fuentes del proyecto (assets/fuentes).
Marcas inventadas: una letra del proyecto, un símbolo chico y un solo color. No imitan ningún emblema real.

Uso:  python3 tools/marcas/hacer_marcas.py [hoja.png]
Deja  assets/marcas/<clave>.png  (juego)  y  web/pocalipto/public/img/marcas/<clave>.webp  (página).
Necesita Google Chrome (dibuja) y Pillow (mide las letras).
"""
import base64, html, json, re, subprocess, sys, tempfile
from pathlib import Path
from PIL import ImageFont

RAIZ = Path(__file__).resolve().parents[2]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
ANCHO, ALTO = 512, 256
FUENTES = {"russo": "RussoOne-Regular", "bungee": "Bungee-Regular", "mano": "PatrickHand-Regular",
	"chakra": "ChakraPetch-Bold", "comic": "Bangers", "vt": "VT323-Regular", "pixel": "PressStart2P-Regular"}


def archivo(f):
	return RAIZ / "assets/fuentes" / (FUENTES[f] + ".ttf")


def T(txt, f, x, y, tam, color, ancho=440, borde="", grosor=0, esp=0, extra=""):
	"""Texto centrado en x que se achica solo hasta entrar en `ancho`."""
	mide = ImageFont.truetype(str(archivo(f)), 100).getlength(txt) / 100
	tam = min(tam, (ancho - esp * len(txt)) / mide)
	b = f' stroke="{borde}" stroke-width="{grosor}" stroke-linejoin="round" paint-order="stroke"' if borde else ""
	e = f' letter-spacing="{esp}"' if esp else ""
	return f'<text x="{x}" y="{y}" font-family="{f}" font-size="{tam:.1f}" text-anchor="middle" fill="{color}"{b}{e} {extra}>{html.escape(txt)}</text>'


def P(d, g=0):
	"""Trazo de un símbolo: relleno si g es 0, línea si no. Toma el color de la marca."""
	return f'<path d="{d}" fill="none" stroke="COLOR" stroke-width="{g}" stroke-linecap="round" stroke-linejoin="round"/>' if g else f'<path d="{d}" fill="COLOR"/>'


def C(x, y, r, g=0, ry=None):
	pinta = f'fill="none" stroke="COLOR" stroke-width="{g}"' if g else 'fill="COLOR"'
	return f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{ry or r}" {pinta}/>'


ZETA = "M-10 -10H10L-10 10H10"
# Símbolos chicos, de un solo color, en una caja de -24 a 24
S = {
	"siesta": P("M-22 14H22M-22 14V-10M22 14V2H-22", 6),
	"luna": P("M6 -22A22 22 0 1 0 22 10A18 18 0 1 1 6 -22Z"),
	"tilde": P("M-18 -18L18 18M18 -18L-18 18", 8),
	"pala": P("M0 -22V4M-8 -22H8", 6) + P("M-11 2H11V12Q0 28 -11 12Z"),
	"sol": C(0, 6, 11) + P("M-22 6H-18M18 6H22M0 -18V-13M-16 -11L-12 -7M16 -11L12 -7M-22 22H22", 5),
	"flecha": P("M20 -14H-14M-4 -24L-14 -14L-4 -4M-14 14H20", 7),
	"enchufe": P("M-8 -22V-10M8 -22V-10M0 12V23", 6) + P("M-15 -10H15V0Q12 13 0 13Q-12 13 -15 0Z"),
	"duna": P("M-24 16Q-12 -16 0 8Q8 -8 24 16Z"),
	"zeta": P(ZETA.replace("10", "17"), 8),
	"tuerca": P("M-11 -20H11L22 0L11 20H-11L-22 0Z", 6) + C(0, 0, 7),
	"papa": C(0, 2, 22, ry=15) ,
	"cadena": C(-10, 0, 12, 6, 8) + C(10, 0, 12, 6, 8),
	"caja": P("M-18 -16H18V18H-18ZM-18 -4H18", 6),
	"pasto": P("M-18 20Q-18 0 -24 -8M-6 20Q-6 -4 -10 -20M6 20Q6 -4 12 -20M18 20Q18 0 24 -8", 6),
	"moneda": C(0, 0, 20, 6) + P("M0 -9V9", 6),
	"pulso": P("M-24 2H-10L-4 -16L6 18L12 2H24", 6),
	"cruz": P("M-9 -23H9L18 -8L8 23H-8L-18 -8Z", 6),
	"pan": P("M-20 18V-2Q-28 -18 -8 -18H8Q28 -18 20 -2V18Z"),
	"reloj": C(0, 0, 20, 6) + P("M0 -10V1L8 6", 5),
	"candado": P("M-11 -2V-10Q-11 -21 0 -21Q11 -21 11 -10", 6) + P("M-18 -3H18V20H-18Z"),
	"rueda": C(0, 0, 19, 7) + C(0, 0, 5),
	"inclinado": P("M-8 22L10 -22", 9),
	"trono": P("M-14 -22V20M-14 4H14V20", 7),
	"bandera": P("M-10 -22V22", 6) + P("M-10 -22L20 -11L-10 0Z"),
	"pedal": P("M-22 14H-6L6 -14H22", 8),
	"golpe": P("M0 -24L6 -8L22 -12L12 2L22 16L5 11L0 24L-5 11L-22 16L-12 2L-22 -12L-6 -8Z"),
	"olas": P("M-24 -6Q-16 -18 -8 -6T8 -6T24 -6M-24 12Q-16 0 -8 12T8 12T24 12", 6),
	"ancla": C(0, -15, 6, 5) + P("M0 -9V20M-18 6Q-16 20 0 20Q16 20 18 6", 6),
	"pluma": P("M-18 22Q-14 -18 20 -22Q20 12 -12 12Z"),
	"gota": P("M0 -24Q18 0 18 8A18 16 0 0 1 -18 8Q-18 0 0 -24Z"),
	"bolsa": P("M-18 -8H18L14 22H-14Z") + P("M-8 -8Q-8 -21 0 -21Q8 -21 8 -8", 5),
	"almohada": P("M-24 -13Q0 -7 24 -13Q18 0 24 13Q0 7 -24 13Q-18 0 -24 -13Z"),
	"suela": C(-3, -8, 11, ry=14) + C(1, 16, 7),
	"pregunta": P("M-11 -11Q-10 -21 1 -21Q13 -20 11 -9Q9 -2 0 2V7", 7) + C(0, 19, 5),
	"valija": P("M-8 -10V-19H8V-10", 6) + P("M-22 -10H22V18H-22Z"),
	"hamaca": P("M-23 -14Q0 28 23 -14M-23 -20V20M23 -20V20", 6),
}

# Clave: marca, modelo, letra, color, símbolo, inclinación.
# Nombres inventados: ninguno es una marca real con una letra cambiada.
CREMA, ORO, CELESTE, VERDE, ROSA, NARANJA = "#fff3d6", "#ffd166", "#a9e4ee", "#c5ec9a", "#ffc4d3", "#ffb067"
MARCAS = {
	"lata": ("LAZYA", "Offski", "russo", CREMA, "siesta", 0),
	"lata_familiar": ("LAZYA", "Napwagon", "russo", CREMA, "hamaca", 0),
	"lata_cargada": ("LAZYA", "Evictsky", "russo", CREMA, "valija", 0),
	"hatch": ("NAPSBURG", "Parknyet", "chakra", CELESTE, "luna", 0),
	"sedan": ("MONDAYOFF", "Sickdayov", "russo", CELESTE, "tilde", -10),
	"rural": ("NOPEVO", "Workov", "bungee", CREMA, "pala", 0),
	"suv": ("HUNGOVER", "Mornink", "chakra", VERDE, "sol", 0),
	"cupe": ("SKIPWORK", "Slacker V8", "comic", NARANJA, "flecha", -10),
	"electrico": ("CHARGELATER", "Voltnyet", "chakra", CELESTE, "enchufe", 0),
	"buggy": ("CHEAPSKI", "Dunebumov", "bungee", ORO, "duna", 0),
	"cross": ("OVERSLEEPI", "125", "russo", VERDE, "zeta", -12),
	"sidecar": ("BARELY", "Workinov", "comic", NARANJA, "tuerca", 0),
	"tractor": ("YAWN", "Potatov", "bungee", VERDE, "papa", 0),
	"acoplado": ("LAZYRUS", "Dragski", "russo", ORO, "cadena", 0),
	"camioneta": ("LOADNYET", "Pickuplater", "russo", CREMA, "caja", 0),
	"cortadora": ("GRASSNAP", "Mowlaterov", "comic", VERDE, "pasto", 0),
	"patrullero": ("BRIBEMOBIL", "Officerov", "chakra", CELESTE, "moneda", 0),
	"ambulancia": ("WUZ ALIVE", "Maybe Still", "russo", CREMA, "pulso", 0),
	"funebre": ("CASKETSKI", "Deadlinov", "mano", CREMA, "cruz", 0),
	"reparto": ("GASNYET", "Krumbsky", "comic", ORO, "pan", 0),
	"bus": ("BUSNYET", "Nevercomesky", "russo", NARANJA, "reloj", 0),
	"blindado": ("OURMONEYSKI", "Vaultnyet", "chakra", ORO, "candado", 0),
	"monopatin": ("SCOOTNYET", "", "chakra", NARANJA, "rueda", -10),
	"segway": ("LEANSKI", "", "russo", CELESTE, "inclinado", -14),
	"silla": ("NOSTANDSKI", "", "chakra", CREMA, "trono", 0),
	"golf": ("BOURGEOISKI", "", "mano", ORO, "bandera", 0),
	"bici_carga": ("PEDALAZY", "", "comic", VERDE, "pedal", 0),
	"chocador": ("CRASHNIK", "", "comic", ORO, "golpe", -8),
	"bote": ("MANYANA", "Rowski", "bungee", CELESTE, "olas", 0),
	"lancha": ("SNOOZNIK", "", "russo", CELESTE, "ancla", -10),
	"cisne": ("SWANSKI", "", "mano", ROSA, "pluma", 0),
	"inodoro": ("FLUSHNIK", "Turdbo", "bungee", CREMA, "gota", 0),
	"supermercado": ("SHOPLIFTSKI", "", "comic", ROSA, "bolsa", 0),
	"cama": ("BEDNIK", "Zzz", "mano", ROSA, "almohada", 0),
	"zapatilla": ("SHOEVIET", "Stinkov", "russo", NARANJA, "suela", 0),
	"salchicha": ("MAYBE MEATSKI", "", "bungee", ROSA, "pregunta", 0),
}


def logo(marca, modelo, letra, color, simbolo, giro):
	"""Símbolo chico arriba, la marca y, si tiene, el modelo abajo. Un color y un borde oscuro fino."""
	baja = 0 if modelo else 18
	cuerpo = f'<g transform="translate(256 {44 + baja}) scale(1.05)">{S[simbolo].replace("COLOR", color)}</g>'
	nombre = T(marca, letra, 0, 0, 104, color, 470 if not giro else 440)
	cuerpo += f'<g transform="translate(256 {158 + baja}) skewX({giro})">{nombre}</g>'
	if modelo:
		cuerpo += T(modelo, "chakra", 256, 214, 42, color, 400, esp=3)
	return f'<g filter="url(#borde)">{cuerpo}</g>'


BORDE = ('<filter id="borde" x="0" y="0" width="100%" height="100%" filterUnits="userSpaceOnUse"><feMorphology in="SourceAlpha" operator="dilate" radius="3" result="g"/>'
	'<feFlood flood-color="#1d1613"/><feComposite in2="g" operator="in" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')
L = {c: logo(*m) for c, m in MARCAS.items()}


def svg(clave):
	"""El SVG completo, con sus fuentes adentro para que se vea igual en cualquier lado."""
	cuerpo = L[clave]
	usa = sorted(set(re.findall(r'font-family="(\w+)"', cuerpo)))
	est = "".join(f"@font-face{{font-family:{f};src:url(data:font/ttf;base64,{base64.b64encode(archivo(f).read_bytes()).decode()})}}" for f in usa)
	return f'<svg xmlns="http://www.w3.org/2000/svg" width="{ANCHO}" height="{ALTO}" viewBox="0 0 {ANCHO} {ALTO}"><style>{est}</style>{BORDE}{cuerpo}</svg>'


PAGINA = """<!doctype html><meta charset=utf8><pre id=sale></pre><script>
const D=__DATOS__, W=__W__, H=__H__, cols=6, cw=300, ch=184;
(async()=>{ const sale={}, k=Object.keys(D), hoja=document.createElement('canvas');
hoja.width=cols*cw; hoja.height=Math.ceil(k.length/cols)*ch; const h=hoja.getContext('2d'); h.fillStyle='#2a2520'; h.fillRect(0,0,hoja.width,hoja.height);
for(const [i,c] of k.entries()){ const im=new Image(); im.src='data:image/svg+xml;base64,'+D[c]; await im.decode(); await new Promise(r=>setTimeout(r,60));
 const l=document.createElement('canvas'); l.width=W; l.height=H; const x=l.getContext('2d'); x.drawImage(im,0,0); await new Promise(r=>setTimeout(r,30)); x.clearRect(0,0,W,H); x.drawImage(im,0,0);
 sale[c]=[l.toDataURL('image/png'), l.toDataURL('image/webp',.9)];
 const px=i%cols*cw, py=Math.floor(i/cols)*ch; h.drawImage(l,px+10,py+8,280,140); h.fillStyle='#cbbd9d'; h.font='14px sans-serif'; h.fillText(c,px+12,py+168); }
sale._hoja=[hoja.toDataURL('image/png')]; document.getElementById('sale').textContent=JSON.stringify(sale); })();
</script>"""


def main():
	juego, web = RAIZ / "assets/marcas", RAIZ / "web/pocalipto/public/img/marcas"
	juego.mkdir(parents=True, exist_ok=True)
	web.mkdir(parents=True, exist_ok=True)
	datos = {c: base64.b64encode(svg(c).encode()).decode() for c in L}
	with tempfile.TemporaryDirectory() as t:
		pag = Path(t) / "p.html"
		pag.write_text(PAGINA.replace("__DATOS__", json.dumps(datos)).replace("__W__", str(ANCHO)).replace("__H__", str(ALTO)))
		dom = subprocess.run([CHROME, "--headless=new", f"--user-data-dir={t}/perfil", "--virtual-time-budget=60000", "--dump-dom", pag.as_uri()],
			capture_output=True, text=True, timeout=180).stdout
	sale = json.loads(re.search(r'<pre id="sale">(.*?)</pre>', dom, re.S).group(1))
	leer = lambda u: base64.b64decode(u.split(",", 1)[1])
	hoja = leer(sale.pop("_hoja")[0])
	if len(sys.argv) > 1:
		Path(sys.argv[1]).write_bytes(hoja)
	for c, (png, webp) in sale.items():
		assert webp.startswith("data:image/webp")
		(juego / f"{c}.png").write_bytes(leer(png))
		(web / f"{c}.webp").write_bytes(leer(webp))
	print(len(sale), "logos")


if __name__ == "__main__":
	main()
