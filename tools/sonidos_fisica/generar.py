"""Genera los sonidos de la física nueva (motor, ruedas, viento, golpes, bici y pasos).

Todo se SINTETIZA con numpy + scipy (no hay grabaciones de nadie), así que no hace falta
apuntar nada en CREDITOS.md. Se guardan en assets/audio/sfx/ como .wav mono de 44,1 kHz.

Uso (desde la carpeta del proyecto):
    python3 tools/sonidos_fisica/generar.py

Los bucles ("loops") se hacen con un fundido cruzado entre el final y el principio,
así no se oye un "clic" cuando vuelven a empezar.
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 44100
SALIDA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx")
rnd = np.random.default_rng(7)


# (19/12/2026) Estos ahora son GRABACIONES REALES (tools/sonidos_fisica/sonidos_reales.py): no se pisan.
REALES = {"rodadura", "derrape", "rueda_libre", "cadena", "paso_1", "paso_2", "paso_3", "paso_4"}


def guardar(nombre, x, pico=0.85):
    if nombre in REALES:
        return
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * pico
    datos = (x * 32767).astype(np.int16)
    os.makedirs(SALIDA, exist_ok=True)
    ruta = os.path.join(SALIDA, nombre + ".wav")
    with wave.open(ruta, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(datos.tobytes())
    print("ok", ruta, f"{len(x) / SR:.2f} s")


def paso_bajo(x, hz, orden=2):
    b, a = signal.butter(orden, hz / (SR / 2), "low")
    return signal.lfilter(b, a, x)


def paso_alto(x, hz, orden=2):
    b, a = signal.butter(orden, hz / (SR / 2), "high")
    return signal.lfilter(b, a, x)


def banda(x, bajo, alto, orden=2):
    b, a = signal.butter(orden, [bajo / (SR / 2), alto / (SR / 2)], "band")
    return signal.lfilter(b, a, x)


def bucle(generar, segundos, fundido=0.25):
    """Genera segundos + fundido y mezcla el sobrante con el principio (bucle sin costura)."""
    n = int(segundos * SR)
    f = int(fundido * SR)
    x = generar(n + f)
    t = np.linspace(0, 1, f)
    entra = np.sin(t * np.pi / 2) ** 2
    x[:f] = x[:f] * entra + x[n:n + f] * (1 - entra)
    return x[:n]


def ruido(n):
    return rnd.standard_normal(n)


def env(n, ataque, caida):
    """Envolvente: sube en 'ataque' segundos y cae exponencialmente con constante 'caida'."""
    t = np.arange(n) / SR
    e = np.exp(-t / caida)
    a = int(ataque * SR)
    if a > 0:
        e[:a] *= np.linspace(0, 1, a)
    return e


# ------------------------------------------------------------------ motores
def motor_explosion():
    """Motor de gasolina al ralentí alto: 4 cilindros, explosiones a 55 Hz (pitch 1.0)."""
    f0 = 55.0
    ciclos = 55  # 1 segundo exacto: el bucle cae justo en un ciclo
    largo = int(SR / f0)
    out = np.zeros(largo * ciclos)
    for c in range(ciclos):
        n = largo
        t = np.arange(n) / SR
        fuerza = 0.75 + 0.25 * rnd.random() + (0.18 if c % 2 == 0 else 0.0)  # "lope" de 4 tiempos
        pulso = np.exp(-t * 140) * fuerza
        tono = (np.sin(2 * np.pi * f0 * t) + 0.5 * np.sin(2 * np.pi * 2 * f0 * t)
                + 0.25 * np.sin(2 * np.pi * 3 * f0 * t + 0.4) + 0.12 * np.sin(2 * np.pi * 5 * f0 * t))
        golpe = paso_bajo(ruido(n), 1200) * np.exp(-t * 400) * 0.6
        out[c * largo:(c + 1) * largo] = pulso * tono + golpe * fuerza
    zumbido = paso_bajo(ruido(len(out)), 180) * 0.25  # escape
    out = paso_bajo(out + zumbido, 1500)
    out = np.tanh(out * 1.8)  # saturación suave: más "carne"
    # el principio y el final se tocan bien porque son ciclos enteros; un fundido corto por si acaso
    return out


def motor_electrico():
    """Silbido de motor eléctrico (el coche de 2026 y la bici)."""
    def g(n):
        t = np.arange(n) / SR
        f = 420.0
        x = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t)
             + 0.12 * np.sin(2 * np.pi * 3.02 * f * t) + 0.05 * np.sin(2 * np.pi * 7 * f * t))
        x *= 0.9 + 0.1 * np.sin(2 * np.pi * 3 * t)
        return x * 0.6 + banda(ruido(n), 300, 2500) * 0.08
    return bucle(g, 1.0, 0.2)


# ------------------------------------------------------------------ ruedas y aire
def rodadura():
    """Ruido de neumáticos sobre asfalto/tierra (grave, tipo rumor)."""
    def g(n):
        x = paso_bajo(np.cumsum(ruido(n)) * 0.02, 500)  # ruido marrón
        x = paso_alto(x, 40)
        grano = banda(ruido(n), 600, 2200) * 0.05  # gravilla
        return x + grano
    return bucle(g, 2.0, 0.4)


def derrape():
    """Chirrido de neumáticos: tonos que tiemblan sobre ruido filtrado."""
    def g(n):
        t = np.arange(n) / SR
        x = np.zeros(n)
        for f, a in [(880, 1.0), (1130, 0.6), (1620, 0.3), (2240, 0.15)]:
            vibra = 1 + 0.012 * np.sin(2 * np.pi * (5 + rnd.random() * 4) * t) + 0.004 * paso_bajo(ruido(n), 20) * 10
            fase = 2 * np.pi * np.cumsum(f * vibra) / SR
            x += a * np.sin(fase)
        x *= 0.7 + 0.3 * paso_bajo(np.abs(ruido(n)), 8) * 4
        return x * 0.5 + banda(ruido(n), 700, 3000) * 0.35
    return bucle(g, 1.6, 0.3)


def viento():
    """Viento que se oye al ir rápido."""
    def g(n):
        t = np.arange(n) / SR
        x = banda(ruido(n), 180, 1400)
        mod = 0.65 + 0.35 * np.sin(2 * np.pi * 0.35 * t) * np.sin(2 * np.pi * 0.13 * t + 1)
        return x * mod
    return bucle(g, 3.0, 0.6)


# ------------------------------------------------------------------ golpes
def golpe_metal(semilla, grave=1.0):
    """Chapa contra algo: un chasquido y parciales que vibran y se apagan."""
    r = np.random.default_rng(semilla)
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f in [95, 210, 333, 517, 790, 1180, 1710]:
        f = f * grave * (0.92 + r.random() * 0.16)
        x += np.sin(2 * np.pi * f * t + r.random() * 6) * np.exp(-t / (0.05 + r.random() * 0.22)) * (0.4 + r.random())
    chasquido = paso_bajo(ruido(n), 4000) * np.exp(-t * 60) * 2.0
    golpe = np.sin(2 * np.pi * 55 * t * (1 - t)) * np.exp(-t * 18) * 1.6
    return np.tanh((x + chasquido + golpe) * 0.9)


def golpe_seco():
    """Golpe blando (contra un infectado o algo de madera/cartón)."""
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 110 * np.exp(-t * 9) + 45
    cuerpo = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14)
    plaf = paso_bajo(ruido(n), 900) * np.exp(-t * 45) * 0.9
    return np.tanh((cuerpo + plaf) * 1.4)


def barril():
    """Bidón de metal vacío: suena a hueco y dura más."""
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f, d, a in [(132, 0.5, 1.0), (281, 0.35, 0.7), (447, 0.25, 0.5), (690, 0.15, 0.4), (1040, 0.08, 0.3)]:
        x += a * np.sin(2 * np.pi * f * t) * np.exp(-t / d)
    x += paso_bajo(ruido(n), 2500) * np.exp(-t * 50)
    return np.tanh(x * 0.9)


def neumatico_golpe():
    """Montón de neumáticos: un 'bomp' de goma."""
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    f = 90 * np.exp(-t * 6) + 50
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    x += paso_bajo(ruido(n), 500) * np.exp(-t * 30) * 0.5
    return x


# ------------------------------------------------------------------ bici
def rueda_libre():
    """Trinquete de la rueda libre (tic-tic-tic). A pitch 1.0 son 16 tics por segundo."""
    n = SR
    x = np.zeros(n)
    tics = 16
    for i in range(tics):
        p = int(i * n / tics)
        m = int(0.006 * SR)
        t = np.arange(m) / SR
        clic = paso_alto(ruido(m), 2500) * np.exp(-t * 900) * (0.8 + rnd.random() * 0.4)
        x[p:p + m] += clic[: len(x[p:p + m])]
    return x


def cadena():
    """Cadena y pedalier al pedalear: un roce suave con un ritmo."""
    def g(n):
        t = np.arange(n) / SR
        x = banda(ruido(n), 1500, 6000) * (0.5 + 0.5 * np.sin(2 * np.pi * 2 * t) ** 2)
        return x * 0.6
    return bucle(g, 1.0, 0.2)


# ------------------------------------------------------------------ pasos
def paso(semilla):
    """Un paso sobre tierra o asfalto: el talón y luego la puntera."""
    r = np.random.default_rng(semilla)
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    x = paso_bajo(ruido(n), 700 + r.random() * 500) * np.exp(-t * 55)
    d = int((0.045 + r.random() * 0.02) * SR)
    punta = paso_bajo(ruido(n - d), 1800) * np.exp(-t[: n - d] * 80) * 0.5
    x[d:] += punta
    x += np.sin(2 * np.pi * 70 * t) * np.exp(-t * 40) * 0.5  # peso del cuerpo
    grava = banda(ruido(n), 2000, 7000) * np.exp(-t * 30) * 0.15
    return x + grava


if __name__ == "__main__":
    guardar("motor_explosion", motor_explosion(), 0.8)
    guardar("motor_electrico", motor_electrico(), 0.7)
    guardar("rodadura", rodadura(), 0.8)
    guardar("derrape", derrape(), 0.7)
    guardar("viento", viento(), 0.8)
    guardar("golpe_metal_1", golpe_metal(1, 1.0))
    guardar("golpe_metal_2", golpe_metal(2, 0.85))
    guardar("golpe_metal_3", golpe_metal(3, 1.2))
    guardar("golpe_seco", golpe_seco())
    guardar("barril", barril())
    guardar("neumatico_golpe", neumatico_golpe())
    guardar("rueda_libre", rueda_libre(), 0.6)
    guardar("cadena", cadena(), 0.6)
    for i in range(4):
        guardar(f"paso_{i + 1}", paso(10 + i), 0.7)
