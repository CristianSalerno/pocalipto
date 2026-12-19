"""Baja modelos 3D de Quaternius (licencia CC0) desde Poly Pizza, que los sirve en GLB.
Lo bajado queda FUERA del proyecto, en ~/modelos_libres/quaternius/<nombre>_<n>.glb, con un info.json
(página de cada modelo) para los créditos. Después se copian a assets/mundo/modelos/ solo los que se usan,
y se escribe assets/mundo/modelos/CREDITOS_MODELOS.md con:  python3 tools/mundo_vivo/bajar_quaternius.py --creditos

uso: python3 tools/mundo_vivo/bajar_quaternius.py "Pine" "Dead Tree" "Fern" ...   (títulos tal como salen en Poly Pizza)
"""
import json, re, sys, urllib.request
from pathlib import Path

DESTINO = Path.home() / "modelos_libres" / "quaternius"
PROYECTO = Path(__file__).resolve().parents[2] / "assets" / "mundo" / "modelos"
CABECERA = {"User-Agent": "Mozilla/5.0"}


def pedir(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=CABECERA), timeout=60) as r:
        return r.read()


def catalogo() -> list:
    s = pedir("https://poly.pizza/u/Quaternius").decode().replace("\\u002F", "/")
    return re.findall(r'"title":"([^"]+)","alt":"[^"]*","creator":\{"username":"([^"]+)"[^}]*\},"url":"/m/(\w+)","previewUrl":"https://static.poly.pizza/([0-9a-f-]+)\.webp","publicID":"\w+","licence":"([^"]+)"', s)


def creditos() -> None:
    info = json.loads((DESTINO / "info.json").read_text())
    filas = ["# Modelos 3D de fuera (todos CC0, de Quaternius vía Poly Pizza)", "", "| Archivo | Autor | Página | Licencia |", "|---|---|---|---|"]
    for glb in sorted(PROYECTO.glob("*.glb")):
        i = info.get(glb.stem, {})
        filas.append(f"| {glb.name} | {i.get('autor', 'Quaternius')} | {i.get('pagina', '')} | {i.get('licencia', 'CC0')} |")
    (PROYECTO / "CREDITOS_MODELOS.md").write_text("\n".join(filas) + "\n")
    print("escrito", PROYECTO / "CREDITOS_MODELOS.md")


if __name__ == "__main__":
    if "--creditos" in sys.argv:
        creditos()
        sys.exit()
    DESTINO.mkdir(parents=True, exist_ok=True)
    info_f = DESTINO / "info.json"
    info = json.loads(info_f.read_text()) if info_f.exists() else {}
    cuenta = {}
    for titulo, autor, pagina, uuid, licencia in catalogo():
        if titulo not in sys.argv[1:] or autor != "Quaternius" or not licencia.startswith("CC0"):
            continue
        cuenta[titulo] = cuenta.get(titulo, 0) + 1
        nombre = re.sub(r"\W+", "_", titulo.lower()) + f"_{cuenta[titulo]}"
        if not (DESTINO / f"{nombre}.glb").exists():
            (DESTINO / f"{nombre}.glb").write_bytes(pedir(f"https://static.poly.pizza/{uuid}.glb"))
        info[nombre] = {"uuid": uuid, "pagina": f"https://poly.pizza/m/{pagina}", "autor": "Quaternius", "licencia": "CC0"}
        print("bajado", nombre)
    info_f.write_text(json.dumps(info, indent=1))
