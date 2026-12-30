#!/usr/bin/env python3
"""Mete en la radio las versiones largas de las canciones (10 en inglés y las mismas 10 en español), todas de una vez.

  python3 tools/propaganda/integrar_largas.py elegidas.json --salida CARPETA   (en seco: no toca el juego)
  python3 tools/propaganda/integrar_largas.py elegidas.json --aplicar          (al juego)

elegidas.json: {"l1": {"flac": "/ruta/l1_7.flac", "fin": 190.5}, "es1": {"flac": "/ruta/es1_7.flac"}, ...}
  l1 a l10 = inglés, es1 a es10 = español. "fin" (opcional): segundo en que se corta; sin él, entera.
  "transcripcion" (opcional): el .json con los tiempos; sin él, PROMO/revision/<nombre del flac>.json.
Lo que falte en el JSON se queda como está. Cada canción es UNA ficha: la versión en español va en la misma, en
"archivo_es", "duracion_es" y "letra_es" (cuál suena lo decide en_espanol(), en scripts/3d/propaganda/emisora.gd).

La letra es la escrita (letras.md y letras_espanol.md), pero solo los versos que SE OYEN y en el orden en que se oyen.
Lo que se oye y no se parece a ningún verso sale en los avisos, para revisarlo a mano.
Solo usa la biblioteca estándar y ffmpeg (de a uno).
"""
import argparse, difflib, json, re, shutil, subprocess, sys, tempfile, unicodedata
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
CANCIONES = "assets/audio/radio/canciones"
FICHAS = "datos/radio_canciones.gd"
IDS = ["malo", "todos", "nadie", "uno", "monedas", "plan", "perro", "lazya", "caballo", "lider"]
VOLUMEN = -17.2      # LUFS: lo medido en las seis cortas (todas entre -17,2 y -17,3)
PICO = -2.0          # dBFS: las cortas no pasan de -2,8
FUNDIDO = 1.5        # segundos, al final
PARECIDO = 0.62      # desde cuánto se da un verso por oído (1 = igual)
HUECO = 4.0          # segundos sin versos a partir de los que se borra el subtítulo


# --- La letra escrita -------------------------------------------------------------------------------------------------

def leer_letras(ruta, espanol):
    """{número: (título, [versos])}"""
    sale = {}
    for trozo in re.split(r"(?m)^## (?=\d+\. )", ruta.read_text(encoding="utf-8"))[1:]:
        trozo = re.split(r"(?m)^## ", trozo)[0]
        numero, titulo = re.match(r"(\d+)\. (.+)", trozo).groups()
        if espanol:
            bloque = re.search(r"```[^\n]*\n(.*?)```", trozo, re.S)
            lineas = bloque.group(1).splitlines() if bloque else []
        else:
            lineas = [f.split("|")[1] for f in trozo.splitlines() if f.startswith("|")]
        versos = [l for l in (x.strip() for x in lineas) if l and l != "English" and not re.match(r"^(\*\*)?\[|^-+$", l)]
        sale[int(numero)] = (titulo.strip(), versos)
    return sale


# --- Alinear ----------------------------------------------------------------------------------------------------------

def limpio(texto):
    t = unicodedata.normalize("NFD", texto.lower().replace("’", "'"))
    t = "".join(c for c in t if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9 ]", "", re.sub(r"[-—…]|\.\.\.", " ", t)).split()


def leer_oido(ruta):
    """[(segundo, final, palabra)]. Cada trozo es [inicio, fin, texto, [[segundo, palabra]...]]; si faltan las palabras
    (la primera toma en español), sus tiempos se reparten según el largo."""
    sale = []
    for trozo in json.loads(ruta.read_text(encoding="utf-8")):
        ini, fin, texto = float(trozo[0]), float(trozo[1]), trozo[2]
        if len(trozo) > 3 and trozo[3]:
            pares = [(float(s), p) for s, p in trozo[3]]
        else:
            palabras, pares, van = texto.split(), [], 0
            total = sum(len(p) + 1 for p in palabras) or 1
            for p in palabras:
                pares.append((ini + (fin - ini) * van / total, p))
                van += len(p) + 1
        for i, (s, p) in enumerate(pares):
            hasta = pares[i + 1][0] if i + 1 < len(pares) else max(fin, s)
            sale += [(s, hasta, x) for x in limpio(p)]
    return sale


def variantes(verso):
    """El verso entero y, si el coro contesta entre paréntesis, también cada parte sola (a veces una no se oye)."""
    sin = re.sub(r"\s+", " ", re.sub(r"\([^)]*\)", "", verso)).strip()
    if sin == verso or not limpio(sin):
        return [verso]
    coro = " ".join(re.findall(r"\([^)]*\)", verso))
    return [verso, sin] + ([coro] if len(limpio(coro)) >= 3 else [])


def alinear(versos, oido):
    """El mejor reparto de lo oído entre los versos. Puede saltar palabras y repetir versos, pero volver atrás cuesta.
    Devuelve [(primera palabra, última + 1, texto, parecido)]."""
    n = len(oido)
    juntas = [w for _, _, w in oido]
    opciones, memoria = {}, {}  # opciones[principio][verso] = [(final, puntos, texto, parecido)]
    for j, verso in enumerate(versos):
        for texto in variantes(verso):
            palabras = limpio(texto)
            largo, escrito = len(palabras), " ".join(palabras)
            if not largo:
                continue
            comparar = difflib.SequenceMatcher(autojunk=False)
            comparar.set_seq2(escrito)
            minimo = 0.85 if largo <= 2 else PARECIDO  # los muy cortos se confunden con cualquier cosa
            for i in range(n):
                for k in range(max(1, round(largo * 0.6)), round(largo * 1.4) + 2):
                    if i + k > n:
                        break
                    trozo = " ".join(juntas[i:i + k])
                    if (trozo, escrito) not in memoria:
                        comparar.set_seq1(trozo)
                        cerca = comparar.real_quick_ratio() >= minimo and comparar.quick_ratio() >= minimo
                        memoria[trozo, escrito] = comparar.ratio() if cerca else 0.0
                    r = memoria[trozo, escrito]
                    if r >= minimo:
                        opciones.setdefault(i, {}).setdefault(j, []).append((i + k, (r - 0.5) * (largo + k) / 2, texto, r))
    # mejor[i][j]: lo mejor hasta la palabra i habiendo cantado j como último verso (-1 = ninguno)
    mejor = [dict() for _ in range(n + 1)]
    mejor[0][-1] = (0.0, None)
    nada = (-1e9, None)
    for i in range(n):
        for j, dato in mejor[i].items():  # saltarse una palabra
            if dato[0] > mejor[i + 1].get(j, nada)[0]:
                mejor[i + 1][j] = dato
        for j, lista in opciones.get(i, {}).items():
            antes, camino = max(((d[0] - salto(p, j), d[1]) for p, d in mejor[i].items()), key=lambda x: x[0])
            for final, puntos, texto, r in lista:
                if antes + puntos > mejor[final].get(j, nada)[0]:
                    mejor[final][j] = (antes + puntos, (camino, (i, final, texto, r)))
    camino = max(mejor[n].values(), key=lambda x: x[0])[1]
    sale = []
    while camino:
        camino, paso = camino
        sale.append(paso)
    return sale[::-1]


def salto(antes, ahora):
    return min(0.05 * (ahora - antes - 1), 0.6) if ahora > antes else 0.8


def armar_letra(versos, oido, duracion):
    """(la letra como va en la ficha, avisos)"""
    oido = [o for o in oido if o[0] < duracion - 1.0]
    letra, avisos, usadas = [], [], set()
    pasos = alinear(versos, oido)
    for n, (a, b, texto, r) in enumerate(pasos):
        usadas.update(range(a, b))
        inicio, final = oido[a][0], oido[b - 1][1]
        letra.append([inicio, texto])
        if r < 0.75:
            avisos.append("%6.1f  dudoso (%.2f): «%s», se oyó «%s»" % (inicio, r, texto, " ".join(o[2] for o in oido[a:b])))
        sigue = oido[pasos[n + 1][0]][0] if n + 1 < len(pasos) else duracion + 99
        if sigue - final > HUECO:
            letra.append([max(final + 1.0, inicio + 1.5), ""])
    for i, l in enumerate(letra):  # el juego los quiere en orden y sin empates
        l[0] = round(max(l[0], letra[i - 1][0] + 0.1) if i else l[0], 1)
    letra = [l for l in letra if l[0] < duracion - 0.2]
    if not letra or letra[-1][1] != "":
        letra.append([round(duracion - 0.1, 1), ""])
    suelto = []
    for i in range(len(oido) + 1):
        if i < len(oido) and i not in usadas:
            suelto.append(oido[i])
        elif suelto:
            if len(suelto) >= 3:
                avisos.append("%6.1f  se oye y no está en la letra: «%s»" % (suelto[0][0], " ".join(o[2] for o in suelto)))
            suelto = []
    avisos.sort()
    dichos = {t for _, t in letra}
    faltan = [v for v in dict.fromkeys(versos) if not dichos & set(variantes(v))]
    if faltan:
        avisos.append("        no se oyen (%d): %s" % (len(faltan), " / ".join(faltan)))
    return letra, avisos


# --- El sonido --------------------------------------------------------------------------------------------------------

def orden(*args):
    r = subprocess.run([str(a) for a in args], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if r.returncode:
        sys.exit("Falló: %s\n%s" % (" ".join(map(str, args)), r.stderr[-1500:]))
    return r


def duracion_de(ruta):
    return float(orden("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", ruta).stdout)


def medir(ruta, filtro=""):
    """(LUFS, pico en dBFS)"""
    t = orden("nice", "-n", "19", "ffmpeg", "-hide_banner", "-nostats", "-threads", "1", "-i", ruta, "-af", filtro + "ebur128=peak=sample", "-f", "null", "-").stderr
    t = t[t.rindex("Summary:"):]
    return float(re.search(r"I:\s+(\S+) LUFS", t).group(1)), float(re.search(r"Peak:\s+(\S+) dBFS", t).group(1))


def exportar(flac, ogg, duracion, calidad):
    corte = "atrim=0:%.3f,afade=t=out:st=%.3f:d=%.3f," % (duracion, max(duracion - FUNDIDO, 0.0), FUNDIDO)
    lufs, pico = medir(flac, corte)
    sube = VOLUMEN - lufs
    filtro = corte + "volume=%.2fdB" % sube
    if pico + sube > PICO:  # solo toca los golpes más fuertes
        filtro += ",alimiter=limit=%.4f:level=false:attack=5:release=60" % 10 ** (PICO / 20)
    # el mismo codificador que las seis cortas: el Vorbis propio de ffmpeg (el de Homebrew no trae libvorbis)
    orden("nice", "-n", "19", "ffmpeg", "-y", "-v", "error", "-threads", "1", "-i", flac, "-map", "0:a:0", "-map_metadata", "-1", "-af", filtro,
        "-ar", "48000", "-ac", "2", "-c:a", "vorbis", "-strict", "-2", "-q:a", calidad, ogg)
    return medir(ogg)


# --- Las fichas -------------------------------------------------------------------------------------------------------

FICHA = r'^\t\{\n\t\t"id": "%s",.*?^\t\},\n'


def comillas(t):
    return '"' + t.replace("\\", "\\\\").replace('"', '\\"') + '"'


def renglones(letra):
    return "".join("\t\t\t[%.1f, %s],\n" % (s, comillas(v)) for s, v in letra)


def leer_ficha(texto, ident):
    """Los campos de una ficha tal como están escritos, o {} si no existe."""
    m = re.search(FICHA % re.escape(ident), texto, re.S | re.M)
    if not m:
        return {}
    sale = dict(re.findall(r'"(titulo|titulo_es|archivo|archivo_es|duracion|duracion_es)": ("(?:[^"\\]|\\.)*"|[\d.]+)', m.group(0)))
    for campo, letra in re.findall(r'"(letra|letra_es)": \[\n(.*?)^\t\t\],\n', m.group(0), re.S | re.M):
        sale[campo] = letra
    return sale


def escribir_ficha(ident, d):
    t = '\t{\n\t\t"id": "%s", "titulo": %s, "titulo_es": %s,\n' % (ident, d["titulo"], d["titulo_es"])
    t += '\t\t"archivo": %s, "duracion": %s, "emisora": "Radio Unanimity",\n' % (d["archivo"], d["duracion"])
    t += '\t\t"letra": [\n%s\t\t],\n' % d["letra"]
    if "archivo_es" in d:
        t += '\t\t"archivo_es": %s, "duracion_es": %s,\n\t\t"letra_es": [\n%s\t\t],\n' % (d["archivo_es"], d["duracion_es"], d["letra_es"])
    return t + "\t},\n"


def poner_ficha(texto, ident, d):
    """Cambia la ficha si ya está; si no, la añade al final. No toca las demás."""
    nueva, vieja = escribir_ficha(ident, d), re.compile(FICHA % re.escape(ident), re.S | re.M)
    if vieja.search(texto):
        return vieja.sub(lambda _: nueva, texto, count=1)
    corte = texto.rindex("\n]") + 1
    return texto[:corte] + nueva + texto[corte:]


def poner_cabecera(texto):
    una = len(re.findall(r'"archivo": ', texto))
    dos = len(re.findall(r'"archivo_es": ', texto))
    nueva = ("## LAS CANCIONES DE LA RADIO: %d, todas cantadas; %d tienen también versión en español (archivo_es, duracion_es\n"
        "## y letra_es), que suena con el juego en español. Las largas las pone tools/propaganda/integrar_largas.py." % (una, dos))
    return re.sub(r"^## LAS CANCIONES DE LA RADIO.*\n(?:## y letra_es\).*\n)?", lambda _: nueva + "\n", texto, count=1, flags=re.M)


def poner_creditos(texto, archivos):
    """La fila de ACE-Step: qué archivos son ahora."""
    lineas = texto.split("\n")
    for i, l in enumerate(lineas):
        if l.startswith("|") and "ACE-Step 1.5" in l and "assets/audio/radio/canciones/" in l:
            l = re.sub(r"Las (seis )?canciones cantadas de la radio( \([^)]*\))?", "Las canciones cantadas de la radio (en inglés y en español)", l)
            lista = ", ".join("`%s`" % x for x in archivos[:-1]) + " y `%s`" % archivos[-1]
            lineas[i] = re.sub(r"(`assets/audio/radio/canciones/`: ).*?( \(\.ogg\))", lambda m: m.group(1) + lista + m.group(2), l)
            return "\n".join(lineas)
    sys.exit("No encuentro la fila de las canciones en CREDITOS.md")


# --- Todo junto -------------------------------------------------------------------------------------------------------

def carpeta_promo():
    for base in [RAIZ, *RAIZ.parents]:  # desde un worktree, la de la carpeta principal
        if (base / "_promo/spotify/letras.md").exists():
            return base / "_promo/spotify"
    return RAIZ / "_promo/spotify"


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("elegidas", type=Path)
    donde = p.add_mutually_exclusive_group(required=True)
    donde.add_argument("--salida", type=Path, help="en seco: todo a esta carpeta")
    donde.add_argument("--aplicar", action="store_true", help="al juego; lo viejo se guarda en _a_borrar/canciones_cortas/")
    p.add_argument("--promo", type=Path, default=carpeta_promo(), help="donde están las letras y revision/")
    p.add_argument("--calidad", default="5", help="la -q:a del Vorbis (menos = archivos más chicos)")
    p.add_argument("--sin-audio", action="store_true", help="solo las fichas (con --salida)")
    a = p.parse_args()
    if a.sin_audio and a.aplicar:
        p.error("--sin-audio es solo para probar con --salida")

    elegidas = json.loads(a.elegidas.read_text(encoding="utf-8"))
    ingles, espanol = leer_letras(a.promo / "letras.md", False), leer_letras(a.promo / "letras_espanol.md", True)
    fichas = (RAIZ / FICHAS).read_text(encoding="utf-8")
    creditos = (RAIZ / "CREDITOS.md").read_text(encoding="utf-8")
    # Primero se comprueba todo; así no queda a medias
    trabajos, males = [], []
    for clave, dato in elegidas.items():
        m = re.fullmatch(r"(l|es)(\d+)", clave)
        if not m or not 1 <= int(m.group(2)) <= len(IDS):
            males.append("%s: no es l1 a l10 ni es1 a es10" % clave)
            continue
        es, numero = m.group(1) == "es", int(m.group(2))
        flac = Path(dato["flac"]).expanduser()
        trans = Path(dato.get("transcripcion") or a.promo / "revision" / (flac.stem + ".json")).expanduser()
        males += ["%s: falta %s" % (clave, f) for f in (flac, trans) if not f.exists()]
        if not (espanol if es else ingles).get(numero, ("", []))[1]:
            males.append("%s: no hay letra" % clave)
        if trans.exists() and not leer_oido(trans):
            males.append("%s: la transcripción está vacía (%s)" % (clave, trans))
        if es and "l%d" % numero not in elegidas and not leer_ficha(fichas, IDS[numero - 1]):
            males.append("%s: hace falta también l%d (es la que suena si no hay español)" % (clave, numero))
        trabajos.append((es, numero, clave, flac, trans, dato.get("fin")))
    if males or not trabajos:
        sys.exit("No se hizo nada:\n  " + "\n  ".join(males or ["el JSON está vacío"]))
    trabajos.sort()

    informe, total = [], 0
    with tempfile.TemporaryDirectory(prefix="radio_") as tmp:
        for es, numero, clave, flac, trans, fin in trabajos:
            ident, cola = IDS[numero - 1], "_es" if es else ""
            titulo, versos = (espanol if es else ingles)[numero]
            entera = duracion_de(flac)
            duracion = round(min(float(fin or entera), entera), 1)
            letra, avisos = armar_letra(versos, leer_oido(trans), duracion)
            d = leer_ficha(fichas, ident)
            d["titulo" + cola] = comillas(titulo)
            d.setdefault("titulo_es", comillas(espanol.get(numero, (titulo,))[0]))
            d["archivo" + cola] = comillas(ident + cola + ".ogg")
            d["duracion" + cola] = "%.1f" % duracion
            d["letra" + cola] = renglones(letra)
            fichas = poner_ficha(fichas, ident, d)
            linea = "%s → %s «%s»: %.1f s, %d versos" % (clave, ident + cola, titulo, duracion, sum(1 for l in letra if l[1]))
            if not a.sin_audio:
                ogg = Path(tmp) / (ident + cola + ".ogg")
                lufs, pico = exportar(flac, ogg, duracion, a.calidad)
                largo = duracion_de(ogg)
                if abs(largo - duracion) > 0.5:
                    sys.exit("%s: el ogg dura %.1f y debía durar %.1f. No se tocó nada." % (clave, largo, duracion))
                total += ogg.stat().st_size
                linea += ", %.1f LUFS, pico %.1f, %.1f MB" % (lufs, pico, ogg.stat().st_size / 1e6)
            informe += [linea] + ["   " + x for x in avisos]
            print("\n".join([linea] + ["   " + x for x in avisos]), flush=True)
        fichas = poner_cabecera(fichas)
        creditos = poner_creditos(creditos, re.findall(r'"archivo(?:_es)?": "(.*?)\.ogg"', fichas))
        base = RAIZ if a.aplicar else a.salida
        for r in (CANCIONES, "datos"):
            (base / r).mkdir(parents=True, exist_ok=True)
        for ogg in sorted(Path(tmp).glob("*.ogg")):
            destino = base / CANCIONES / ogg.name
            if a.aplicar and destino.exists():
                viejo = RAIZ / "_a_borrar/canciones_cortas" / ogg.name
                viejo.parent.mkdir(parents=True, exist_ok=True)
                if not viejo.exists():  # si se aplica dos veces, se conserva la primera
                    shutil.copy2(destino, viejo)
            shutil.copyfile(ogg, destino)
        (base / FICHAS).write_text(fichas, encoding="utf-8")
        (base / "CREDITOS.md").write_text(creditos, encoding="utf-8")
        if not a.aplicar:
            (base / "informe.txt").write_text("\n".join(informe) + "\n", encoding="utf-8")
    print("\nListo en %s: %d audios, %.1f MB." % (base, len(trabajos), total / 1e6))
    if a.aplicar:
        print("Falta que Godot importe los .ogg nuevos (abrir el proyecto o --import) y pasar probar_letra.gd.")


if __name__ == "__main__":
    main()
