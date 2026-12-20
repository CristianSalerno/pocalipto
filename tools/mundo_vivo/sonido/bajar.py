"""Baja de Freesound (solo licencia CC0) lo que le falta a la biblioteca para el SONIDO VIVO (lotes 8, 9 y 10
de MUNDO_VIVO.md): fauna, infectados, ruiditos de suspenso, cuerpo de Guido, pasos y ambientes.
Mismo método que tools/sonidos_fisica/bajar_freesound.py: la clave va en ~/sonidos_libres/freesound.txt y lo bajado
queda en ~/sonidos_libres/freesound/<tema>/ con un indice.json (id, nombre, autor, link, licencia).

uso: python3 tools/mundo_vivo/sonido/bajar.py              (todos los temas)
     python3 tools/mundo_vivo/sonido/bajar.py vivo_zombi   (solo ese)
Después: python3 tools/mundo_vivo/sonido/armar.py (recorta y deja los archivos en assets/audio/mundo/).
"""
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

LIBRES = Path.home() / "sonidos_libres"
API = "https://freesound.org/apiv2/search/text/"
POR_BUSQUEDA = 12

# tema: [(búsqueda, duración máxima en segundos)]
BUSQUEDAS = {
    "vivo_bichos": [("mosquito buzz", 20), ("mosquito flying", 20), ("crickets night", 120), ("cricket chirping", 60),
                    ("cicada", 90), ("frogs night", 120), ("frog chorus", 120), ("toad", 40), ("flies swarm", 60),
                    ("fly buzzing", 20)],
    "vivo_pajaros": [("songbird", 30), ("bird chirp", 15), ("sparrow", 20), ("blackbird song", 30), ("bird song forest", 40),
                     ("birds flying away", 8), ("bird flock take off", 8), ("bird wings flap", 6), ("crow caw", 15),
                     ("raven call", 15), ("owl hoot", 20), ("owl", 20), ("dog bark distant", 25), ("dog howl", 25)],
    "vivo_zombi": [("zombie groan", 8), ("zombie moan", 8), ("zombie growl", 8), ("zombie breathing", 10),
                   ("zombie scream", 6), ("zombie attack", 6), ("zombie eating", 15), ("zombie death", 6),
                   ("zombie pain", 6), ("zombie snarl", 6), ("undead", 8), ("ghoul", 8), ("monster breathing", 10),
                   ("zombie sniff", 6), ("eating flesh", 12)],
    "vivo_suspenso": [("twig snap", 3), ("stick break", 3), ("branch crack", 4), ("leaves rustle", 6),
                      ("footsteps leaves", 6), ("can kick", 3), ("tin can", 3), ("bottle roll", 5), ("bottle clink", 3),
                      ("glass crunch", 4), ("broken glass step", 4), ("door creak", 6), ("metal sheet", 6),
                      ("corrugated metal", 6), ("wood creak", 5), ("floor creak", 5), ("water drip", 15),
                      ("dripping", 20), ("radio static", 15), ("walkie talkie static", 10), ("radio voice distorted", 10),
                      ("metal bang distant", 5), ("debris fall", 5)],
    "vivo_cuerpo": [("heavy breathing", 20), ("panting", 20), ("out of breath", 15), ("breathing scared", 15),
                    ("heartbeat", 20), ("exhale relief", 5), ("gasp", 3)],
    "vivo_pasos": [("footsteps mud", 15), ("footsteps concrete", 15), ("footsteps asphalt", 15), ("footsteps dirt", 15),
                   ("footsteps grass", 15), ("footsteps gravel", 15), ("footsteps wood floor", 15),
                   ("footsteps water", 15), ("footsteps leaves forest", 15), ("zombie footsteps drag", 15)],
    "vivo_ambiente": [("forest ambience day", 180), ("meadow ambience", 180), ("countryside ambience", 180),
                      ("night ambience", 180), ("wind trees", 120), ("wind field", 120), ("rain ambience", 180),
                      ("room tone", 60), ("abandoned building ambience", 120), ("empty town ambience", 180),
                      ("distant city hum", 120)],
}


def buscar(clave: str, texto: str, dur_max: float) -> list:
    q = {
        "query": texto,
        "filter": f'license:"Creative Commons 0" duration:[0.2 TO {dur_max}]',
        "sort": "score",
        "fields": "id,name,username,license,duration,previews,avg_rating,num_ratings,url,tags,channels",
        "page_size": POR_BUSQUEDA,
        "token": clave,
    }
    with urllib.request.urlopen(API + "?" + urllib.parse.urlencode(q), timeout=30) as r:
        return json.load(r)["results"]


def nombre_archivo(s: dict) -> str:
    limpio = re.sub(r"[^a-zA-Z0-9]+", "_", Path(s["name"]).stem).strip("_")[:50]
    return f"{s['id']}_{limpio}.ogg"


def bajar(par: tuple) -> None:
    url, destino = par
    try:
        with urllib.request.urlopen(url, timeout=60) as r:
            destino.write_bytes(r.read())
    except Exception as e:  # noqa: BLE001 (sigue con los demás)
        print("falló", destino.name, e)


def main() -> None:
    clave = (LIBRES / "freesound.txt").read_text().strip()
    for tema in sys.argv[1:] or list(BUSQUEDAS):
        carpeta = LIBRES / "freesound" / tema
        carpeta.mkdir(parents=True, exist_ok=True)
        indice_path = carpeta / "indice.json"
        indice = json.loads(indice_path.read_text()) if indice_path.exists() else {}
        faltan = []
        for texto, dur in BUSQUEDAS[tema]:
            try:
                resultados = buscar(clave, texto, dur)
            except Exception as e:  # noqa: BLE001
                print("búsqueda falló:", texto, e)
                continue
            for s in resultados:
                if "Creative Commons 0" not in s["license"] and "publicdomain/zero" not in s["license"]:
                    continue
                archivo = nombre_archivo(s)
                if not (carpeta / archivo).exists():
                    faltan.append((s["previews"]["preview-hq-ogg"], carpeta / archivo))
                indice[archivo] = {"id": s["id"], "nombre": s["name"], "autor": s["username"], "link": s["url"],
                                   "licencia": s["license"], "duracion": round(s["duration"], 2),
                                   "nota": round(s.get("avg_rating") or 0, 2), "votos": s.get("num_ratings", 0),
                                   "busqueda": texto, "etiquetas": s.get("tags", [])[:12]}
            time.sleep(1.0)
        with ThreadPoolExecutor(8) as pool:
            list(pool.map(bajar, faltan))
        indice_path.write_text(json.dumps(indice, indent=1, ensure_ascii=False))
        print(f"{tema}: {len(indice)} sonidos")


if __name__ == "__main__":
    main()
