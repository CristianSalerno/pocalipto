"""Arma los sonidos de la física con GRABACIONES REALES (Freesound, licencia CC0: dominio público, no piden
nada: ni nombrarlos ni pagar). Mismo método que Freedom Fleet (tools/sonidos_reales.py de ese proyecto).

Primero: python3 tools/sonidos_fisica/bajar_freesound.py   (baja las grabaciones a ~/sonidos_libres/freesound/)
Después: python3 tools/sonidos_fisica/sonidos_reales.py      (recorta y deja los .wav en assets/audio/sfx/)
         python3 tools/sonidos_fisica/sonidos_reales.py bici (solo los que empiezan así)

Conie/Pablo (19/12/2026): «los sonidos son malos; necesitamos ruido a bicicleta; darse contra un árbol suena a
caño metálico contra el piso y no a un golpe sutil de madera; falta sonido de choques, derrapes; distinto con
batería y pedaleando solo. El del auto (motor) está perfecto» → el motor del coche NO se toca.

Un golpe se corta en su parte más fuerte con el largo justo; un bucle se corta en la parte más pareja y se le
cruzan las puntas para que no se note la costura. Mono, 44,1 kHz. Lo usado queda anotado en
assets/audio/sfx/CREDITOS_SONIDOS_FISICA.md (y resumido en CREDITOS.md).
"""
import json
import os
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfiltfilt

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SFX = os.path.join(RAIZ, "assets", "audio", "sfx")
LIBRES = os.path.expanduser("~/sonidos_libres/freesound")
SR = 44100

# nombre en el juego: (tema/archivo (basta el número), largo en s, "golpe" | "bucle", cuál golpe | desde qué s, volumen)
# volumen: para golpes, el pico; para bucles, el volumen medio (RMS).
ELEGIDOS: dict = {
    # --- Bici: rueda libre (tic-tic al dejar de pedalear), cadena, ruedas, motor eléctrico de la batería
    "rueda_libre": ("poca_bici/274481", 1.6, "bucle", 0.0, 0.16),
    "cadena": ("poca_bici/426731", 4.0, "bucle", 1.0, 0.14),
    "rodadura_bici": ("poca_bici/218301", 5.0, "bucle", 2.0, 0.14),
    "motor_ebike": ("poca_ebike/697379", 4.0, "bucle", 2.0, 0.12),
    "bici_frenazo": ("poca_derrape/437537", 1.6, "golpe", 0, 0.7),  # (de una vez: al clavar el freno)
    "bici_choque_1": ("poca_bici/78483", 1.4, "golpe", 0, 0.9),
    "bici_choque_2": ("poca_bici/534161", 1.2, "golpe", 0, 0.9),
    "bici_cae_1": ("poca_bici/419116", 1.2, "golpe", 0, 0.85),
    "bici_cae_2": ("poca_bici/707010", 1.8, "golpe", 0, 0.85),
    "bici_pata": ("poca_bici/78979", 0.8, "golpe", 0, 0.6),
    # --- Coche: ruedas, derrape, choques (de leve a fuerte), roce contra la pared, puertas
    "rodadura": ("poca_rodar/251662", 5.0, "bucle", 2.0, 0.12),
    "derrape": ("poca_derrape/178889", 3.0, "bucle", 0.5, 0.14),
    "choque_auto_leve_1": ("poca_choque/807438", 0.7, "golpe", 0, 0.7),
    "choque_auto_leve_2": ("poca_choque/321482", 1.0, "golpe", 0, 0.6),
    "choque_auto_medio_1": ("poca_choque/151624", 0.6, "golpe", 0, 0.85),
    "choque_auto_medio_2": ("poca_choque/807437", 1.0, "golpe", 0, 0.85),
    "choque_auto_fuerte_1": ("poca_choque/237375", 2.0, "golpe", 0, 0.95),
    "choque_auto_fuerte_2": ("poca_choque/592388", 2.0, "golpe", 0, 0.95),
    "roce_metal": ("poca_choque/534853", 3.0, "bucle", 0.5, 0.12),
    "puerta_abre": ("poca_puerta_auto/335102", 1.4, "golpe", 0, 0.7),
    "puerta_cierra_1": ("poca_puerta_auto/629315", 1.0, "golpe", 0, 0.8),
    "puerta_cierra_2": ("poca_puerta_auto/778421", 0.5, "golpe", 0, 0.8),
    # --- Árbol: golpe de madera sordo + hojas que se sacuden (nada de metal)
    "arbol_golpe_1": ("poca_arbol/381610", 0.8, "golpe", 0, 0.8),
    "arbol_golpe_2": ("poca_arbol/672573", 1.0, "golpe", 0, 0.8),
    "arbol_golpe_3": ("poca_arbol/269717", 1.0, "golpe", 0, 0.8),
    "arbol_hojas": ("poca_arbol/540278", 1.2, "golpe", 0, 0.5),
    # --- Pared (hormigón, ladrillo) y cuerpos
    "pared_golpe_1": ("poca_pared/342535", 0.8, "golpe", 0, 0.8),
    "pared_golpe_2": ("poca_pared/342534", 0.8, "golpe", 0, 0.8),
    "cuerpo_golpe": ("poca_pared/344402", 0.9, "golpe", 0, 0.8),
    # --- Caerse de la bici o tirarse del coche en marcha: golpe de cuerpo y ropa que roza al rodar
    "caida_1": ("poca_caida/346694", 1.4, "golpe", 0, 0.8),
    "caida_2": ("poca_caida/417994", 1.6, "golpe", 0, 0.8),
    "rodar_ropa": ("poca_caida/494789", 0.9, "golpe", 0, 0.5),
    # --- Pasos: botas sobre piedra (los mismos que usa Freedom Fleet), cuatro pisadas distintas
    **{f"paso_{i + 1}": ("pasos/521590", 0.35, "golpe", i, 0.6) for i in range(4)},
}


# Grabaciones muy brillantes (siseo de fondo): se les bajan los agudos (Hz)
PASA_BAJOS = {"cadena": 6500.0, "rueda_libre": 7500.0, "motor_ebike": 8000.0, "rodadura_bici": 7000.0}


def ruta(fuente: str) -> str:
    carpeta, numero = fuente.split("/")
    carpeta = os.path.join(LIBRES, carpeta)
    for archivo in sorted(os.listdir(carpeta)):
        if archivo.startswith(numero + "_"):
            return os.path.join(carpeta, archivo)
    raise FileNotFoundError(fuente + " (¿falta correr bajar_freesound.py?)")


def leer(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def rms(x: np.ndarray) -> float:
    return float(np.sqrt(np.mean(x * x)) + 1e-9)


def envolvente(x: np.ndarray, ventana: float) -> np.ndarray:
    w = max(1, int(ventana * SR))
    acum = np.concatenate([[0.0], np.cumsum(x * x)])
    desde = np.arange(len(x)) - w // 2
    izq = np.clip(desde, 0, len(x))
    der = np.clip(desde + w, 0, len(x))
    return np.sqrt((acum[der] - acum[izq]) / w)


def golpe(x: np.ndarray, largo: float, cual: int) -> np.ndarray:
    """El golpe más fuerte (o el n-ésimo), arrancando un pelito antes del ataque, con la cola que se apaga."""
    n = int(largo * SR)
    env = envolvente(x, 0.01)
    picos, tapado = [], np.zeros(len(env), dtype=bool)
    orden = np.argsort(env)[::-1]
    sep = int(0.25 * SR)
    for i in orden:
        if tapado[i]:
            continue
        if env[i] < env[orden[0]] * 0.2 or len(picos) > cual:
            break
        picos.append(int(i))
        tapado[max(0, i - sep):i + sep] = True
    pico = picos[min(cual, len(picos) - 1)]
    a = pico
    while a > 0 and env[a] > env[pico] * 0.1 and pico - a < int(0.25 * SR):
        a -= 1
    a = max(0, a - int(0.005 * SR))
    y = x[a:a + n].copy()
    if len(y) < n:
        y = np.pad(y, (0, n - len(y)))
    fi = int(0.003 * SR)
    y[:fi] *= np.linspace(0, 1, fi)
    fo = min(len(y) // 3, int(0.25 * SR))
    y[-fo:] *= np.linspace(1, 0, fo) ** 2
    return y


def bucle(x: np.ndarray, largo: float, desde: float) -> np.ndarray:
    """La parte más pareja del largo pedido, con las puntas cruzadas (sin costura al repetirse)."""
    x = x[int(desde * SR):]
    n = int(largo * SR)
    cruce = int(min(0.4, largo * 0.15) * SR)
    if len(x) < n + cruce:
        raise ValueError(f"muy corto para un bucle de {largo} s")
    env = envolvente(x, 0.3)
    mejor, mejor_v = 0, 1e9
    for a in range(0, len(x) - n - cruce, int(0.25 * SR)):
        e = env[a:a + n]
        v = float(np.std(e) / (np.mean(e) + 1e-9))
        if v < mejor_v:
            mejor, mejor_v = a, v
    y = x[mejor:mejor + n].copy()
    cola = x[mejor + n:mejor + n + cruce]
    t = np.linspace(0, 1, cruce)
    y[:cruce] = y[:cruce] * np.sqrt(t) + cola * np.sqrt(1 - t)
    return y


def armar(nombre: str, fuente: str, largo: float, tipo: str, desde, volumen: float) -> None:
    x = leer(ruta(fuente))
    x = x - np.mean(x)
    x = sosfiltfilt(butter(2, 30.0, "high", fs=SR, output="sos"), x)  # lo que no se oye y come margen
    if nombre in PASA_BAJOS:
        x = sosfiltfilt(butter(4, PASA_BAJOS[nombre], "low", fs=SR, output="sos"), x)
    if tipo == "golpe":
        y = golpe(x, largo, int(desde))
        y *= volumen / (float(np.abs(y).max()) + 1e-9)
    else:
        y = bucle(x, largo, float(desde))
        y *= volumen / rms(y)
        pico = float(np.abs(y).max())
        if pico > 0.95:
            y *= 0.95 / pico
    wavfile.write(os.path.join(SFX, nombre + ".wav"), SR, (np.clip(y, -1.0, 1.0) * 32767.0).astype(np.int16))


def credito(fuente: str) -> dict:
    p = ruta(fuente)
    tema, archivo = os.path.relpath(p, LIBRES).split("/", 1)
    with open(os.path.join(LIBRES, tema, "indice.json")) as f:
        return json.load(f)[archivo]


def main() -> None:
    filtro = sys.argv[1:]
    creditos_path = os.path.join(SFX, "CREDITOS_SONIDOS_FISICA.md")
    filas = {}
    if os.path.exists(creditos_path):
        for linea in open(creditos_path):
            if linea.startswith("| ") and not linea.startswith("| Sonido") and not linea.startswith("| ---"):
                filas[linea.split("|")[1].strip()] = linea
    for nombre, (fuente, largo, tipo, desde, volumen) in ELEGIDOS.items():
        if filtro and not any(nombre.startswith(f) for f in filtro):
            continue
        armar(nombre, fuente, largo, tipo, desde, volumen)
        c = credito(fuente)
        filas[nombre] = f"| {nombre} | {c['nombre']} | {c['autor']} | {c['link']} | CC0 |\n"
        print(f"{nombre:22s} <- {c['nombre']} ({c['autor']})")
    with open(creditos_path, "w") as f:
        f.write("# Sonidos de la física (grabaciones reales)\n\nTodos de Freesound con licencia CC0 (dominio público): "
                "no hace falta nombrar a nadie ni pagar. Se anotan igual para saber de dónde salió cada uno "
                "(tools/sonidos_fisica/sonidos_reales.py).\n\n| Sonido | Original | Autor | Link | Licencia |\n"
                "| --- | --- | --- | --- | --- |\n")
        for nombre in sorted(filas):
            f.write(filas[nombre])


if __name__ == "__main__":
    main()
