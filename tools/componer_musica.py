#!/usr/bin/env python3
"""Regenera los dos loops originales de Pocalipto (NumPy y FFmpeg)."""
from pathlib import Path
import subprocess
import numpy as np

RATE = 32_000
TAU = 2 * np.pi
DEST = Path(__file__).resolve().parents[1] / "assets" / "audio"


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def fase(t, f):
    return TAU * f * t


def instrumento(tipo, nota, t):
    p = fase(t, hz(nota))
    if tipo == "pad":
        return .72 * np.sin(p) + .21 * np.sin(p * 2.002) + .07 * np.sin(p * 3.005)
    if tipo == "pulso":
        return .73 * np.sin(p) + .23 * np.sin(2 * p) + .10 * np.sin(3 * p)
    if tipo == "campana":
        return .64 * np.sin(p) + .23 * np.sin(2.009 * p) + .11 * np.sin(2.744 * p) + .06 * np.sin(4.151 * p)
    # Percusión hecha sólo con osciladores, no con muestras de terceros.
    return .66 * np.sin(fase(t, 35) + 10 * (1 - np.exp(-t * 16))) + .24 * np.exp(-t * 18) * np.sin(1961 * t)


def colocar(pista, tiempo, duracion, nota, tipo, volumen, paneo=0):
    t = np.arange(round(duracion * RATE)) / RATE
    if tipo == "pad":
        envolvente = np.sin(np.pi * t / duracion) ** 1.7 * (.89 + .11 * np.sin(fase(t, .37)))
    else:
        ataque, caida = {"pulso": (.025, .24), "campana": (.036, .7), "golpe": (.007, .11)}[tipo]
        entrada = np.sin(np.pi / 2 * np.clip(t / ataque, 0, 1)) ** 2
        salida = np.sin(np.pi / 2 * np.clip((duracion - t) / .12, 0, 1)) ** 2
        envolvente = entrada * salida * np.exp(-t / caida)
    muestra = instrumento(tipo, nota, t) * envolvente * volumen
    # El audio que excede el final del compás vuelve al comienzo: cola continua.
    inicio = round(tiempo * RATE) % len(pista)
    n = min(len(muestra), len(pista) - inicio)
    ganancias = np.sqrt(np.array([1 - paneo, 1 + paneo]) * .5)
    pista[inicio:inicio+n] += muestra[:n, None] * ganancias
    pista[:len(muestra)-n] += muestra[n:, None] * ganancias


def textura(pista, semilla, volumen):
    # Un susurro armónico de metal/aire con frecuencias cuantizadas al periodo
    # completo. La señal y su pendiente cierran en el punto exacto del bucle.
    rng = np.random.default_rng(semilla)
    duracion = len(pista) / RATE
    t = np.arange(len(pista)) / RATE
    for _ in range(32):
        f = round(rng.uniform(55, 460) * duracion) / duracion
        phase = rng.uniform(0, TAU)
        mod = .65 + .35 * np.cos(fase(t, rng.integers(1, 7) / duracion) + phase)
        amplitud = volumen * mod * np.sin(fase(t, f) + phase) / 9
        paneo = rng.uniform(-.7, .7)
        pista += amplitud[:, None] * np.sqrt(np.array([1 - paneo, 1 + paneo]) * .5)


def exportar(nombre, pista):
    DEST.mkdir(parents=True, exist_ok=True)
    # Microfundido para que tampoco se oiga el corte si el decodificador
    # Vorbis recorta unas pocas muestras en los extremos del paquete.
    punta = RATE // 25
    rampa = np.sin(np.linspace(0, np.pi / 2, punta)) ** 2
    pista[:punta] *= rampa[:, None]
    pista[-punta:] *= rampa[::-1, None]
    subprocess.run([
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-f", "f32le",
        "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "1",
        str(DEST / nombre),
    ], input=np.asarray(pista, dtype="<f4").tobytes(), check=True)


def menu():
    # 8 compases × 4 pulsos a 72 BPM; motivo quebrado en re menor.
    pulso = 5 / 6
    pista = np.zeros((round(pulso * 32 * RATE), 2))
    textura(pista, 8804, .037)
    armonias = [(38, 45, 50, 53), (34, 41, 46, 50), (31, 38, 46, 50), (33, 40, 46, 49)]
    for i, acorde in enumerate(armonias):
        inicio = i * 8 * pulso
        for nota, pano, fuerza in zip(acorde, [0, -.52, .43, .14], [.25, .085, .092, .066]):
            colocar(pista, inicio - .35, 9.25 * pulso, nota, "pad", fuerza, pano)
        for paso in [0, 1.5, 2.5, 4, 5.5, 6.75]:
            nota = acorde[0] + (12 if paso in [2.5, 6.75] else 0)
            colocar(pista, inicio + paso * pulso, .9, nota, "pulso", .15 if paso == 0 else .09)
        for paso in [0, 4, 7.5]:
            colocar(pista, inicio + paso * pulso, .53, 0, "golpe", .15 if paso == 0 else .08, .08)
    for paso, nota in [(0.75, 62), (2, 65), (3.5, 64), (6.25, 57), (9, 62),
                       (12, 65), (14.5, 69), (16.75, 67), (18.5, 62), (22, 58),
                       (25, 61), (26.75, 64), (29, 58), (30.25, 57)]:
        colocar(pista, paso * pulso, 2.1, nota, "campana", .135, -.26)
        colocar(pista, paso * pulso + .31, 2, nota, "campana", .045, .48)
        colocar(pista, paso * pulso + .67, 1.7, nota, "campana", .017, -.54)
    return pista


def ambiente():
    # El mismo motivo aparece fragmentado entre zumbidos de maquinaria.
    pista = np.zeros((36 * RATE, 2))
    textura(pista, 2026, .067)
    for tiempo, midi, fuerza, paneo in [
        (-2, 38, .20, 0), (6.5, 34, .18, -.18), (15.5, 31, .19, .16), (24.5, 33, .18, -.10),
        (2, 57, .055, .62), (12, 58, .052, -.52), (20, 53, .048, .59), (29, 49, .063, -.45),
    ]:
        colocar(pista, tiempo, 11.5, midi, "pad", fuerza, paneo)
    for tiempo, midi in [(2.25, 62), (10.4, 65), (16.8, 64), (23.3, 57), (31.7, 61)]:
        colocar(pista, tiempo, 2.35, midi, "campana", .056, -.35)
        colocar(pista, tiempo + .65, 2.1, midi, "campana", .024, .5)
    for tiempo in [5, 5.83, 13, 19.25, 20.25, 25.9, 33.2]:
        colocar(pista, tiempo, .6, 0, "golpe", .052, -.12)
    return pista


if __name__ == "__main__":
    exportar("amanece_el_oxido.ogg", menu())
    exportar("la_ciudad_se_apaga.ogg", ambiente())
