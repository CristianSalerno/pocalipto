"""Busca en Freesound grabaciones REALES con licencia CC0 (dominio público) para la física de Pocalipto
y baja la versión de escucha en buena calidad. Mismo método que Freedom Fleet (~/sonidos_libres/freesound.py):
la clave va en ~/sonidos_libres/freesound.txt y lo bajado queda en ~/sonidos_libres/freesound/<tema>/ con un
indice.json (id, nombre, autor, link, licencia) para saber de dónde salió cada uno.

uso: python3 tools/sonidos_fisica/bajar_freesound.py            (todos los temas)
     python3 tools/sonidos_fisica/bajar_freesound.py poca_bici  (solo ese)
Después: python3 tools/sonidos_fisica/sonidos_reales.py (recorta y deja los .wav en assets/audio/sfx/).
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
CLAVE = (LIBRES / "freesound.txt").read_text().strip()
API = "https://freesound.org/apiv2/search/text/"
POR_BUSQUEDA = 12

BUSQUEDAS = {
    "poca_bici": [("bicycle freewheel", 20), ("bike freewheel ticking", 20), ("bicycle chain pedaling", 30),
                  ("bicycle riding", 40), ("bicycle pass by", 15), ("electric bike motor", 30), ("e-bike", 30),
                  ("electric motor whine", 20), ("bicycle brake squeal", 6), ("bicycle crash", 6), ("bicycle drop", 5),
                  ("bike fall", 5), ("bicycle kickstand", 4), ("bicycle bell", 3), ("bike rattle", 10)],
    "poca_choque": [("car crash", 8), ("car crash metal", 8), ("car hit wall", 6), ("car impact", 5), ("car bump", 4),
                    ("metal crunch", 4), ("car body hit", 4), ("fender bender", 6), ("car scrape wall", 10),
                    ("metal scrape", 8), ("dumpster hit", 4)],
    "poca_puerta_auto": [("car door open", 4), ("car door close", 4), ("car door slam", 4), ("car door", 5),
                         ("old car door", 5), ("seatbelt", 4)],
    "poca_derrape": [("tire screech", 8), ("tire skid", 8), ("car skid", 8), ("tires squeal", 8), ("car drift", 15),
                     ("bike skid gravel", 5), ("skid gravel", 6)],
    "poca_arbol": [("tree trunk hit", 4), ("hit tree", 4), ("wood thud heavy", 3), ("log impact", 3), ("wood impact heavy", 3),
                   ("tree impact", 4), ("leaves rustle shake", 5), ("branches shake", 5)],
    "poca_pared": [("concrete impact", 3), ("brick wall hit", 3), ("concrete hit heavy", 3), ("stone impact", 3),
                   ("body hit wall", 3), ("thud", 2)],
    "poca_caida": [("body fall ground", 4), ("body roll ground", 5), ("body fall concrete", 4), ("tumble fall", 5),
                   ("person fall", 4), ("land on ground", 3), ("clothes rustle", 3)],
    "poca_ebike": [("electric scooter", 30), ("electric scooter ride", 30), ("hub motor", 20), ("ebike", 30),
                   ("electric bicycle", 30), ("electric scooter pass by", 15), ("electric wheelchair motor", 20), ("electric skateboard", 30)],
    "poca_rodar": [("road noise car interior", 40), ("tyre road noise", 30), ("car driving gravel", 30),("tires asphalt", 30), ("car tires road interior", 30), ("bicycle tires road", 30),
                   ("rolling on gravel", 20), ("wind car window", 30)],
}


def buscar(texto: str, dur_max: float) -> list:
    q = {
        "query": texto,
        "filter": f'license:"Creative Commons 0" duration:[0.2 TO {dur_max}]',
        "sort": "score",
        "fields": "id,name,username,license,duration,previews,avg_rating,num_ratings,url,tags",
        "page_size": POR_BUSQUEDA,
        "token": CLAVE,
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
    except Exception as e:
        print("falló", destino.name, e)


def main() -> None:
    for tema in sys.argv[1:] or list(BUSQUEDAS):
        carpeta = LIBRES / "freesound" / tema
        carpeta.mkdir(parents=True, exist_ok=True)
        indice_path = carpeta / "indice.json"
        indice = json.loads(indice_path.read_text()) if indice_path.exists() else {}
        faltan = []
        for texto, dur in BUSQUEDAS[tema]:
            for s in buscar(texto, dur):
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
