"""Formato intermedio entre numpy y Godot: <nombre>.json (lista de campos) + <nombre>.bin (los números seguidos).
Lo lee tools/personajes/empaquetar.gd y lo convierte en recursos del juego."""
import json, os
import numpy as np

SALIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "salida")


def guardar(nombre, tipo, campos, datos=None, carpeta=SALIDA):
    """campos: {nombre: arreglo}. Flotantes -> f32, enteros -> i32."""
    os.makedirs(carpeta, exist_ok=True)
    lista, pos = [], 0
    with open(os.path.join(carpeta, nombre + ".bin"), "wb") as f:
        for k, a in campos.items():
            a = np.asarray(a); a = np.ascontiguousarray(a, np.int32 if a.dtype.kind in "iub" else np.float32)
            f.write(a.tobytes())
            lista.append(dict(nombre=k, tipo="i32" if a.dtype == np.int32 else "f32", forma=list(a.shape), desde=pos))
            pos += a.nbytes
    def limpio(x):
        if isinstance(x, dict): return {k: limpio(v) for k, v in x.items()}
        if isinstance(x, (list, tuple, np.ndarray)): return [limpio(v) for v in x]
        return x.item() if isinstance(x, np.generic) else x
    with open(os.path.join(carpeta, nombre + ".json"), "w") as f:
        json.dump(dict(nombre=nombre, tipo=tipo, campos=lista, datos=limpio(datos or {})), f)
