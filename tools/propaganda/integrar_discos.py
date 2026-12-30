#!/usr/bin/env python3
"""Pone en la radio los dos discos definitivos (10 canciones en inglés y las mismas en español) y rehace datos/radio_canciones.gd.

  python3 tools/propaganda/integrar_discos.py CARPETA_SPOTIFY [id ...]

Usa los discos terminados (para_subir/EN 0n ….mp3 y ES 0n ….mp3) y sus subtítulos (para_youtube/v2/i<n>.srt y e<n>.srt, alineados con la voz).
Con ids (malo, sopa…) solo exporta de nuevo esos audios; las fichas se rehacen siempre todas.
"""
import re, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import integrar_largas as largas

# id en el juego, número en el disco, título en inglés, título en español
DISCO = [
    ("nadie", 1, "Nobody Works", "Nadie trabaja"),
    ("todos", 2, "Everything Belongs to Everyone", "Todo es de todos"),
    ("malo", 3, "Tax the Bad Man", "Cóbrenle al malo"),
    ("sopa", 4, "There Is No Soup", "No hay sopa"),
    ("monedas", 5, "Spare Change", "Monedita"),
    ("exploto", 6, "It Did Not Explode", "No explotó"),
    ("perro", 7, "My Dog Filed a Report", "Mi perro me denunció"),
    ("lazya", 8, "Eleven Years for a Lazya", "Once años por un Lazya"),
    ("caballo", 9, "The Gayest Horse in the Nation", "El caballo más gay de la nación"),
    ("lider", 10, "The Leader Is Dead", "El Líder está muerto"),
]
HUECO = 0.15  # segundos sin voz a partir de los que se quita el subtítulo (si no se canta, no se muestra nada)


def segundos(t):
    h, m, s = t.replace(",", ".").split(":")
    return int(h) * 3600 + int(m) * 60 + float(s)


def letra(srt):
    versos = []
    for trozo in srt.read_text(encoding="utf-8").strip().split("\n\n"):
        lineas = trozo.split("\n")
        a, b = map(segundos, lineas[1].split(" --> "))
        versos.append((a, b, " ".join(lineas[2:])))
    salida = []
    for i, (a, b, texto) in enumerate(versos):
        salida.append((a, texto))
        if i + 1 == len(versos) or versos[i + 1][0] - b > HUECO:
            salida.append((b, ""))
    return salida


def main():
    origen, solo = Path(sys.argv[1]), sys.argv[2:]
    carpeta = largas.RAIZ / largas.CANCIONES
    trabajos = []
    for ide, n, *_ in DISCO:
        for prefijo, cola in (("EN", ""), ("ES", "_es")):
            mp3 = next((origen / "para_subir").glob("%s %02d *.mp3" % (prefijo, n)))
            trabajos.append((ide, mp3, carpeta / (ide + cola + ".ogg"), largas.duracion_de(mp3)))

    def exportar(t):
        ide, mp3, ogg, dura = t
        if not solo or ide in solo:
            print(ogg.name, "%.1f s, %.1f LUFS, pico %.1f" % ((dura,) + tuple(largas.exportar(str(mp3), str(ogg), dura, "3"))), flush=True)
        return ogg.name, dura
    with ThreadPoolExecutor(4) as grupo:
        duraciones = dict(grupo.map(exportar, trabajos))

    fichas = largas.RAIZ / largas.FICHAS
    cabeza = fichas.read_text(encoding="utf-8").split("const LISTA := [")[0]
    f = ["const LISTA := ["]
    for ide, n, en, es in DISCO:
        f += ["\t{", '\t\t"id": "%s", "titulo": %s, "titulo_es": %s,' % (ide, largas.comillas(en), largas.comillas(es))]
        for cola, srt in (("", "i%d.srt" % n), ("_es", "e%d.srt" % n)):
            ogg = ide + cola + ".ogg"
            f.append('\t\t"archivo%s": "%s", "duracion%s": %.1f,%s' % (cola, ogg, cola, duraciones[ogg], "" if cola else ' "emisora": "Radio Unanimity",'))
            f.append('\t\t"letra%s": [' % cola)
            f += ["\t\t\t[%.2f, %s]," % (s, largas.comillas(v)) for s, v in letra(origen / "para_youtube" / "v2" / srt)]
            f.append("\t\t],")
        f.append("\t},")
    fichas.write_text(cabeza + "\n".join(f + ["]", ""]), encoding="utf-8")


main()
