"""Arma los sonidos del SONIDO VIVO (lotes 8, 9 y 10 de MUNDO_VIVO.md) a partir de lo bajado de Freesound (CC0)
y de síntesis (sintesis.py) para lo que no hay. Deja todo en assets/audio/mundo/<grupo>/ y los créditos en
assets/audio/mundo/CREDITOS_SONIDO_VIVO.md.

uso: python3 tools/mundo_vivo/sonido/armar.py                 (todo)
     python3 tools/mundo_vivo/sonido/armar.py bichos pajaros  (solo esos grupos)

Reglas:
  - Lo que suena EN UN SITIO (bichos, pájaros, infectados, pasos, ruiditos) va en MONO: si no, Godot no puede
    llevarlo de un oído al otro. Los fondos que suenan "alrededor" (ambiente, tensión) van en estéreo.
  - Se recorta el silencio, se normaliza (golpes por pico, bucles por volumen medio) y se le cruzan las puntas
    a los bucles para que no se note la costura.
  - Lo corto (≤ 1,5 s) se guarda en WAV (se carga rápido y sin gastar CPU); lo largo en OGG (pesa diez veces menos).

Cómo se elige la fuente:
  "carpeta/123456"        → ese sonido exacto (número de Freesound)
  "carpeta?búsqueda#n"    → el n-ésimo resultado (0 = el mejor) de esa búsqueda en el indice.json
"""
import json
import os
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sintesis  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SALIDA = os.path.join(RAIZ, "assets", "audio", "mundo")
LIBRES = os.path.expanduser("~/sonidos_libres/freesound")
SR = 44100
LARGO_WAV = 1.5  # hasta esto, WAV; más largo, OGG

# Tipos: ("entero", largo máx, pico) · ("bucle", largo, rms, desde) · ("golpes", cuántos, largo, pico)
# Opciones extra al final (dict): "bajos": pasa-bajos en Hz, "agudos": pasa-altos en Hz, "estereo": True, "tono": factor
RECETAS: dict = {
    # ------------------------------------------------------------------ LOTE 8: bichos
    "bichos/mosquito_1": ("vivo_bichos/662970", ("bucle", 3.0, 0.2, 1.0), {"agudos": 250.0}),
    "bichos/mosquito_2": ("bichos/409354", ("bucle", 1.6, 0.2, 0.2), {"agudos": 250.0}),
    "bichos/mosca_1": ("bichos/443059", ("bucle", 2.5, 0.2, 0.3), {"agudos": 120.0}),
    "bichos/mosca_2": ("vivo_bichos/703589", ("bucle", 3.0, 0.2, 1.0), {"agudos": 120.0}),
    "bichos/mosca_3": ("vivo_bichos/656042", ("bucle", 3.0, 0.2, 1.0), {"agudos": 120.0}),
    "bichos/enjambre_1": ("vivo_bichos/399244", ("bucle", 8.0, 0.16, 2.0), {"agudos": 150.0}),
    "bichos/enjambre_2": ("vivo_bichos/709277", ("bucle", 6.0, 0.16, 1.0), {"agudos": 150.0}),
    "bichos/grillos_1": ("naturaleza/856836", ("bucle", 10.0, 0.14, 2.0), {"agudos": 1500.0}),
    "bichos/grillos_2": ("vivo_bichos/753272", ("bucle", 8.0, 0.14, 1.0), {"agudos": 1500.0}),
    "bichos/grillos_3": ("vivo_bichos/822932", ("bucle", 5.0, 0.14, 0.3), {"agudos": 1500.0}),
    "bichos/chicharra_1": ("vivo_bichos/824923", ("bucle", 10.0, 0.14, 1.0), {"agudos": 900.0}),
    "bichos/chicharra_2": ("vivo_bichos/824922", ("bucle", 8.0, 0.14, 1.0), {"agudos": 900.0}),
    "bichos/ranas_1": ("vivo_bichos/482117", ("bucle", 10.0, 0.14, 1.0), {"agudos": 150.0}),
    "bichos/ranas_2": ("vivo_bichos/868875", ("bucle", 10.0, 0.14, 5.0), {"agudos": 150.0}),
    "bichos/ranas_3": ("vivo_bichos/462863", ("bucle", 8.0, 0.14, 1.0), {"agudos": 120.0}),
    # ------------------------------------------------------------------ LOTE 8: pájaros, cuervos, lechuza, perro
    **{f"pajaros/canto_{i + 1}": (f"vivo_pajaros/{n}", ("entero", 3.5, 0.7), {"agudos": 900.0})
       for i, n in enumerate([189527, 189528, 189533, 189529, 189531, 855901, 868165, 799265])},
    **{f"pajaros/aleteo_{i + 1}": (f"vivo_pajaros/{n}", ("entero", 3.0, 0.8), {"agudos": 150.0})
       for i, n in enumerate([872635, 241032, 164480, 330966, 616623])},
    **{f"pajaros/cuervo_{i + 1}": (f"vivo_pajaros/{n}", ("entero", 3.5, 0.8), {"agudos": 250.0})
       for i, n in enumerate([741366, 813115, 536732, 75162, 346318, 716962])},
    **{f"pajaros/lechuza_{i + 1}": (f"vivo_pajaros/{n}", ("entero", 4.0, 0.7), {"agudos": 150.0})
       for i, n in enumerate([465697, 558214, 871237, 784609, 593603])},
    **{f"pajaros/perro_{i + 1}": (f"vivo_pajaros/{n}", ("entero", 3.5, 0.8), {"agudos": 200.0})
       for i, n in enumerate([581478, 792440, 813116, 155322, 837622, 382736])},
    # ------------------------------------------------------------------ LOTE 8: ambientes (estéreo, alrededor)
    "ambiente/viento": ("viento?wind strong#0", ("bucle", 24.0, 0.12, 2.0), {"estereo": True}),
    "ambiente/campo": ("naturaleza/452186", ("bucle", 24.0, 0.1, 1.0), {"estereo": True}),
    "ambiente/bosque": ("vivo_pajaros/223449", ("bucle", 24.0, 0.1, 1.0), {"estereo": True}),
    "ambiente/noche": ("naturaleza/715682", ("bucle", 24.0, 0.1, 2.0), {"estereo": True}),
    "ambiente/lluvia": ("naturaleza/387063", ("bucle", 24.0, 0.12, 2.0), {"estereo": True}),
    "ambiente/tormenta": ("tormenta?heavy rain#0", ("bucle", 24.0, 0.13, 2.0), {"estereo": True}),
    # ------------------------------------------------------------------ LOTE 9: voces del infectado por estado
    **{f"zombi/quieto_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.0, 0.8), {"agudos": 70.0})
       for i, n in enumerate([426409, 491821, 754441, 445983, 445991, 784769])},
    **{f"zombi/deambula_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([196720, 196719, 196718, 445993, 445994, 797708, 417820, 417825, 417824, 754439, 754440, 594010])},
    **{f"zombi/alerta_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([264068, 445992, 463721, 676477, 594008, 594009])},
    **{f"zombi/te_vio_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([435651, 179345, 678437, 703317, 416052, 555415])},
    **{f"zombi/persigue_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([565788, 204820, 804460, 204821, 555417, 555416, 133974, 323819])},
    **{f"zombi/ataca_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([452321, 452325, 452324, 452320, 452319, 452318])},
    **{f"zombi/come_{i + 1}": (f"vivo_zombi/{n}", ("entero", 5.0, 0.8), {"agudos": 70.0})
       for i, n in enumerate([448089, 338266, 236331, 339191, 255162, 155973])},
    **{f"zombi/herido_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([555425, 555423, 555421, 555419, 555420, 555422, 555424, 555426, 115884])},
    **{f"zombi/muere_{i + 1}": (f"vivo_zombi/{n}", ("entero", 3.5, 0.8), {"agudos": 70.0})
       for i, n in enumerate([555411, 555412, 151710, 163440, 163446, 169058, 445986])},
    # ------------------------------------------------------------------ LOTE 9: ruiditos de suspenso
    **{f"suspenso/hojas_{i + 1}": (f, ("entero", 1.5, 0.7), {}) for i, f in enumerate(
        ["extra?dry grass rustle#0", "extra?dry grass rustle#1", "extra?straw#0", "extra?straw#1"])},
    **{f"suspenso/lata_{i + 1}": (f"metal?metal clink#{i}", ("entero", 1.5, 0.7), {}) for i in range(3)},
    **{f"suspenso/vidrio_{i + 1}": (f"objetos?glass bottle break#{i}", ("entero", 2.0, 0.7), {}) for i in range(3)},
    **{f"suspenso/puerta_{i + 1}": (f"puerta?door creak open slowly#{i}", ("entero", 3.0, 0.7), {}) for i in range(3)},
    **{f"suspenso/chapa_{i + 1}": (f, ("entero", 3.0, 0.7), {}) for i, f in enumerate(
        ["restos?metal gate creak#0", "restos?metal gate creak#1", "susurros?metal groan#0"])},
    **{f"suspenso/madera_{i + 1}": (f, ("entero", 2.0, 0.7), {}) for i, f in enumerate(
        ["madera?old wood creak#0", "madera?old wood creak#1", "madera?old wood creak#2", "madera?wood plank creak#0"])},
    "suspenso/gotera": ("susurros?water drip cave#0", ("golpes", 5, 0.5, 0.6), {"agudos": 200.0}),
    **{f"suspenso/radio_{i + 1}": (f, ("entero", 3.5, 0.5), {"agudos": 300.0, "bajos": 5000.0}) for i, f in enumerate(
        ["estatica?radio static#0", "estatica?radio static#1", "susurros?shortwave radio#0"])},
    # ------------------------------------------------------------------ LOTE 9: cuerpo de Guido
    "cuerpo/respiracion": ("vivo_zombi/653104", ("bucle", 5.0, 0.2, 0.3), {"agudos": 120.0}),
    "cuerpo/jadeo_1": ("vivo_zombi/396048", ("entero", 3.0, 0.7), {"agudos": 120.0}),
    "cuerpo/jadeo_2": ("respiracion?inhale deep breath#0", ("entero", 2.5, 0.7), {"agudos": 120.0}),
    **{f"cuerpo/alivio_{i + 1}": (f"respiracion?exhale relief#{i}", ("entero", 2.5, 0.7), {"agudos": 120.0}) for i in range(3)},
    # ------------------------------------------------------------------ LOTE 9: pasos según el suelo (6 pisadas de cada)
    "pasos/pasto": ("pasos?footsteps grass#0", ("golpes", 6, 0.4, 0.7), {}),
    "pasos/grava": ("pasos?footsteps gravel#0", ("golpes", 6, 0.4, 0.7), {}),
    "pasos/arena": ("pasos?footsteps sand#0", ("golpes", 6, 0.4, 0.7), {}),
    "pasos/tierra": ("pasos?footsteps sand#1", ("golpes", 6, 0.4, 0.7), {"bajos": 3000.0}),
    "pasos/piedra": ("pasos?footsteps stone#0", ("golpes", 6, 0.35, 0.7), {}),
    "pasos/madera": ("pasos?footsteps wood#0", ("golpes", 6, 0.4, 0.7), {}),
    "pasos/agua": ("pasos?footstep water shallow#0", ("golpes", 6, 0.5, 0.7), {}),
    "pasos/barro": ("pasos?footstep water shallow#1", ("golpes", 6, 0.45, 0.7), {"bajos": 1400.0}),
}


# Lo que no está bajado se sintetiza (ver sintesis.py): nombre → función
SINTETIZADOS: dict = {
    "ambiente/interior": sintesis.interior,
    "ambiente/barrio": sintesis.barrio,
    **{f"suspenso/ramita_{i + 1}": (lambda sr, i=i: sintesis.ramita(sr, i)) for i in range(4)},
    **{f"suspenso/botella_{i + 1}": (lambda sr, i=i: sintesis.botella(sr, i)) for i in range(3)},
    "cuerpo/latido": sintesis.latido,
    # LOTE 10: capas de tensión (estéreo, alrededor)
    "tension/fondo": sintesis.fondo,
    "tension/inquietud": sintesis.inquietud,
    "tension/pulso": sintesis.pulso,
    "tension/persecucion": sintesis.persecucion,
    "tension/subida": sintesis.subida,
    "tension/alivio": sintesis.alivio,
}


# ---------------------------------------------------------------------------------------------- fuentes

def _indice(carpeta: str) -> dict:
    with open(os.path.join(LIBRES, carpeta, "indice.json")) as f:
        return json.load(f)


def ruta(fuente: str) -> tuple:
    """(ruta del archivo, datos del índice) de una fuente "carpeta/123" o "carpeta?búsqueda#n"."""
    if "?" in fuente:
        carpeta, resto = fuente.split("?", 1)
        busqueda, n = resto.rsplit("#", 1)
        indice = _indice(carpeta)
        hallados = [k for k, s in indice.items() if s.get("busqueda") == busqueda
                    and os.path.exists(os.path.join(LIBRES, carpeta, k))]
        archivo = hallados[int(n)]
        return os.path.join(LIBRES, carpeta, archivo), indice[archivo]
    carpeta, numero = fuente.split("/")
    indice = _indice(carpeta)
    for archivo in sorted(os.listdir(os.path.join(LIBRES, carpeta))):
        if archivo.startswith(numero + "_"):
            return os.path.join(LIBRES, carpeta, archivo), indice[archivo]
    raise FileNotFoundError(fuente)


def leer(path: str, canales: int) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", str(canales), "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    return x.reshape(-1, canales) if canales > 1 else x


# ---------------------------------------------------------------------------------------------- recortes

def rms(x: np.ndarray) -> float:
    return float(np.sqrt(np.mean(x * x)) + 1e-9)


def envolvente(x: np.ndarray, ventana: float) -> np.ndarray:
    m = x if x.ndim == 1 else x.mean(axis=1)
    w = max(1, int(ventana * SR))
    acum = np.concatenate([[0.0], np.cumsum(m * m)])
    desde = np.arange(len(m)) - w // 2
    izq = np.clip(desde, 0, len(m))
    der = np.clip(desde + w, 0, len(m))
    return np.sqrt((acum[der] - acum[izq]) / w)


def fundidos(y: np.ndarray, entrada: float, salida: float) -> np.ndarray:
    fi = min(len(y) // 4, int(entrada * SR))
    fo = min(len(y) // 3, int(salida * SR))
    forma = np.ones(len(y))
    if fi > 0:
        forma[:fi] = np.linspace(0, 1, fi)
    if fo > 0:
        forma[-fo:] *= np.linspace(1, 0, fo) ** 2
    return y * (forma if y.ndim == 1 else forma[:, None])


def entero(x: np.ndarray, largo: float) -> np.ndarray:
    """Todo el sonido sin el silencio de las puntas (y como mucho `largo` segundos desde el ataque)."""
    env = envolvente(x, 0.02)
    umbral = env.max() * 0.04
    hay = np.where(env > umbral)[0]
    a = max(0, hay[0] - int(0.01 * SR))
    b = min(len(x), hay[-1] + int(0.08 * SR), a + int(largo * SR))
    return fundidos(x[a:b].copy(), 0.004, min(0.15, (b - a) / SR * 0.3))


def golpes(x: np.ndarray, cuantos: int, largo: float) -> list:
    """Los `cuantos` golpes más fuertes (pasos, gotas...), separados entre sí, en el orden en que suenan."""
    env = envolvente(x, 0.01)
    n = int(largo * SR)
    sep = int(max(0.18, largo * 0.6) * SR)
    tapado = np.zeros(len(env), dtype=bool)
    picos = []
    for i in np.argsort(env)[::-1]:
        if len(picos) >= cuantos or env[i] < env.max() * 0.15:
            break
        if tapado[i]:
            continue
        picos.append(int(i))
        tapado[max(0, i - sep):i + sep] = True
    salida = []
    for pico in sorted(picos):
        a = pico
        while a > 0 and env[a] > env[pico] * 0.12 and pico - a < int(0.08 * SR):
            a -= 1
        y = x[a:a + n].copy()
        if len(y) < n // 2:
            continue
        salida.append(fundidos(y, 0.003, min(0.12, largo * 0.4)))
    return salida


def bucle(x: np.ndarray, largo: float, desde: float) -> np.ndarray:
    """La parte más pareja del largo pedido, con las puntas cruzadas (no se nota dónde vuelve a empezar)."""
    x = x[int(desde * SR):]
    n = int(largo * SR)
    cruce = int(min(0.5, largo * 0.15) * SR)
    if len(x) < n + cruce:  # muy corto: se usa lo que hay
        n = len(x) - cruce
    env = envolvente(x, 0.3)
    mejor, mejor_v = 0, 1e9
    for a in range(0, max(1, len(x) - n - cruce), int(0.25 * SR)):
        e = env[a:a + n]
        v = float(np.std(e) / (np.mean(e) + 1e-9))
        if v < mejor_v:
            mejor, mejor_v = a, v
    y = x[mejor:mejor + n].copy()
    cola = x[mejor + n:mejor + n + cruce]
    t = np.linspace(0, 1, len(cola))
    if y.ndim > 1:
        t = t[:, None]
    y[:len(cola)] = y[:len(cola)] * np.sqrt(t) + cola * np.sqrt(1 - t)
    return y


# ---------------------------------------------------------------------------------------------- guardar

def guardar(nombre: str, y: np.ndarray, es_bucle: bool) -> str:
    """WAV si es corto, OGG si es largo. Borra la versión del otro formato si quedó de antes."""
    y = np.clip(y, -1.0, 1.0)
    base = os.path.join(SALIDA, nombre)
    os.makedirs(os.path.dirname(base), exist_ok=True)
    largo = len(y) / SR
    for ext in (".wav", ".ogg"):
        if os.path.exists(base + ext):
            os.remove(base + ext)
    if largo <= LARGO_WAV:
        wavfile.write(base + ".wav", SR, (y * 32767.0).astype(np.int16))
        return base + ".wav"
    # (el ffmpeg de Homebrew no trae libvorbis: se usa soundfile → pip install --user soundfile)
    import soundfile
    soundfile.write(base + ".ogg", y.astype(np.float32), SR, format="OGG", subtype="VORBIS")
    return base + ".ogg"


def filtrar(x: np.ndarray, extra: dict) -> np.ndarray:
    eje = 0
    x = sosfiltfilt(butter(2, max(30.0, extra.get("agudos", 30.0)), "high", fs=SR, output="sos"), x, axis=eje)
    if "bajos" in extra:
        x = sosfiltfilt(butter(4, extra["bajos"], "low", fs=SR, output="sos"), x, axis=eje)
    return x


def armar(nombre: str, fuente: str, tipo: tuple, extra: dict) -> list:
    path, datos = ruta(fuente)
    estereo = extra.get("estereo", False)
    x = leer(path, 2 if estereo else 1)
    x = x - x.mean(axis=0)
    x = filtrar(x, extra)
    if extra.get("tono", 1.0) != 1.0:  # cambiar el tono = cambiar la velocidad (más grave y más lento)
        n = int(len(x) / extra["tono"])
        x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x) if x.ndim == 1 else x
    hechos = []
    if tipo[0] == "entero":
        y = entero(x, tipo[1])
        hechos.append(guardar(nombre, y * tipo[2] / (np.abs(y).max() + 1e-9), False))
    elif tipo[0] == "bucle":
        y = bucle(x, tipo[1], tipo[3])
        y *= tipo[2] / rms(y)
        pico = float(np.abs(y).max())
        if pico > 0.95:
            y *= 0.95 / pico
        hechos.append(guardar(nombre, y, True))
    elif tipo[0] == "golpes":
        for i, y in enumerate(golpes(x, tipo[1], tipo[2])):
            hechos.append(guardar(f"{nombre}_{i + 1}", y * tipo[3] / (np.abs(y).max() + 1e-9), False))
    return [(h, datos) for h in hechos]


def main() -> None:
    grupos = sys.argv[1:]
    creditos_path = os.path.join(SALIDA, "CREDITOS_SONIDO_VIVO.md")
    filas = {}
    if os.path.exists(creditos_path):
        for linea in open(creditos_path):
            if linea.startswith("| ") and not linea.startswith("| Sonido") and not linea.startswith("| ---"):
                filas[linea.split("|")[1].strip()] = linea
    for nombre, (fuente, tipo, extra) in RECETAS.items():
        if grupos and nombre.split("/")[0] not in grupos:
            continue
        for path, c in armar(nombre, fuente, tipo, extra):
            clave = os.path.relpath(path, SALIDA)
            filas[clave] = f"| {clave} | {c['nombre']} | {c['autor']} | {c['link']} | CC0 |\n"
            print(f"{clave:34s} <- {c['nombre'][:40]} ({c['autor']})")
    for nombre, funcion in SINTETIZADOS.items():
        if grupos and nombre.split("/")[0] not in grupos:
            continue
        y, es_bucle = funcion(SR)
        path = guardar(nombre, y, es_bucle)
        clave = os.path.relpath(path, SALIDA)
        filas[clave] = f"| {clave} | síntesis (tools/mundo_vivo/sonido/sintesis.py) | Pocalipto | - | propio |\n"
        print(f"{clave:34s} <- síntesis")
    with open(creditos_path, "w") as f:
        f.write("# Sonido vivo: de dónde sale cada sonido\n\nLos de Freesound son todos CC0 (dominio público: no hace falta "
                "nombrar a nadie ni pagar); se anotan igual. Los demás son síntesis propia. Lo arma "
                "tools/mundo_vivo/sonido/armar.py.\n\n| Sonido | Original | Autor | Link | Licencia |\n"
                "| --- | --- | --- | --- | --- |\n")
        for clave in sorted(filas):
            if os.path.exists(os.path.join(SALIDA, clave)):  # (sin las filas de archivos que ya no están)
                f.write(filas[clave])


if __name__ == "__main__":
    main()
