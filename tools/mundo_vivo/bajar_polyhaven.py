"""Baja texturas de Poly Haven (https://polyhaven.com, licencia CC0: uso libre, sin obligación de nombrar al autor).
Mismo método que Freedom Fleet. Lo bajado queda FUERA del proyecto, en ~/texturas_libres/polyhaven/<id>/
(diff.jpg = color, nor_gl.jpg = relieve, rough.jpg = aspereza) con un info.json (autores y enlace) para los créditos.

uso: python3 tools/mundo_vivo/bajar_polyhaven.py leafy_grass brown_mud_03 ...   (por defecto a 1k)
     python3 tools/mundo_vivo/bajar_polyhaven.py --solo-color id1 id2            (solo el color, para elegir)
"""
import json
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

DESTINO = Path.home() / "texturas_libres" / "polyhaven"
MAPAS = {"diff": "Diffuse", "nor_gl": "nor_gl", "rough": "Rough"}
CABECERA = {"User-Agent": "bajar-texturas/1.0"}


def pedir(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=CABECERA), timeout=60) as r:
        return r.read()


def bajar(idn: str, solo_color: bool, tam: str = "1k") -> str:
    carpeta = DESTINO / idn
    carpeta.mkdir(parents=True, exist_ok=True)
    archivos = json.loads(pedir(f"https://api.polyhaven.com/files/{idn}"))
    if not (carpeta / "info.json").exists():
        info = json.loads(pedir(f"https://api.polyhaven.com/info/{idn}"))
        (carpeta / "info.json").write_text(json.dumps({"id": idn, "nombre": info.get("name"), "autores": list(info.get("authors", {})),
                                                       "link": f"https://polyhaven.com/a/{idn}", "licencia": "CC0"}, ensure_ascii=False, indent=1))
    for corto, largo in MAPAS.items():
        if solo_color and corto != "diff":
            continue
        salida = carpeta / f"{corto}.jpg"
        if salida.exists():
            continue
        if largo not in archivos:
            print("  (sin", largo, "en", idn + ")")
            continue
        salida.write_bytes(pedir(archivos[largo][tam]["jpg"]["url"]))
    return idn


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    solo = "--solo-color" in sys.argv
    with ThreadPoolExecutor(6) as hilos:
        for hecho in hilos.map(lambda i: bajar(i, solo), args):
            print("bajado", hecho)
