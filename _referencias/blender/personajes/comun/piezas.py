"""Herramientas para modelar pelos, lentes, sombreros y ropa sobre los cuerpos ya exportados (salida/).
Coordenadas = las del juego: metros, Y arriba, el personaje mira a -Z, pies en 0. "Der" = +X, "Izq" = -X.
Se usa con python3 normal (numpy, scipy, PIL); con el Python de Blender solo sirven leer() y formato.guardar()."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from comun import formato

HUESOS = ["Cadera", "Tronco", "Pecho", "Cabeza", "HombroIzq", "CodoIzq", "HombroDer", "CodoDer", "MusloIzq", "RodillaIzq", "MusloDer", "RodillaDer"]
CUERPOS = ["neutro", "gordo", "flaco", "enano", "gorda", "flaca"]


def leer(nombre):
    """salida/<nombre>.json+.bin -> (campos {nombre: arreglo}, datos)"""
    d = json.load(open(os.path.join(formato.SALIDA, nombre + ".json"))); b = open(os.path.join(formato.SALIDA, nombre + ".bin"), "rb").read(); c = {}
    for x in d["campos"]:
        n = int(np.prod(x["forma"])); c[x["nombre"]] = np.frombuffer(b, np.int32 if x["tipo"] == "i32" else np.float32, n, x["desde"]).reshape(x["forma"]).copy()
    return c, d["datos"]


def cabeza(cuerpo="neutro", cara="comun"):
    """dict v, n, tri, uv de la piel de la cabeza (4952 vértices, MISMO orden en todos los cuerpos) + ojos (centros)."""
    c, d = leer(cuerpo + "_cabeza")
    return dict(v=c["v"] + c["cara_" + cara], n=c["cara_n_" + cara], tri=c["idx"], uv=c["uv"], ojo_v=c["ojo_v"] + c["cara_ojo_" + cara], ojo_tri=c["ojo_idx"], ojos=np.array(d["ojos"]))


def cuerpo(nombre):
    """dict v, n, uv, tri, manos (triángulos del antebrazo simple), col (r brazo, g pierna, b tronco), W (N x 12), art, alto.
    13280 vértices, MISMO orden en todos los cuerpos (los triángulos también, salvo dónde corta el antebrazo)."""
    c, d = leer(nombre + "_cuerpo"); W = np.zeros((len(c["v"]), 12), np.float32); f = np.arange(len(W))[:, None]
    np.add.at(W, (np.repeat(f, 4, 1), c["huesos"]), c["pesos"])
    return dict(v=c["v"], n=c["n"], uv=c["uv"], tri=c["idx"], manos=c["idx_manos"], col=c["col"], W=W, art={k: np.array(x) for k, x in d["art"].items()}, alto=d["alto"])


def anclar(v, K=6, radio=.02, solo=None):
    """A qué puntos de la cabeza (neutro, cara comun) sigue cada vértice de la pieza: (ancla N x K, ancla_peso N x K).
    radio grande = la pieza sigue la forma general; chico = cada arruga. solo = índices de la cabeza permitidos."""
    from scipy.spatial import cKDTree
    h = cabeza()["v"]; ids = np.arange(len(h)) if solo is None else np.asarray(solo); m = min(len(ids), K * 8 if radio > .01 else K)
    d, i = cKDTree(h[ids]).query(v, m); d = d.reshape(len(v), m); i = i.reshape(len(v), m)
    if m > K: s = np.linspace(0, m - 1, K).astype(int); d = d[:, s]; i = i[:, s]
    w = np.exp(-((d - d[:, :1]) / radio) ** 2) + 1e-6
    return ids[i].astype(np.int32), (w / w.sum(1, keepdims=True)).astype(np.float32)


def cuatro(W):
    """N x 12 -> huesos y pesos N x 4"""
    i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); return i.astype(np.int32), (w / w.sum(1, keepdims=True)).astype(np.float32)


def tangentes(v, n, uv, tri):
    e1, e2 = v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]; a, b = uv[tri[:, 1]] - uv[tri[:, 0]], uv[tri[:, 2]] - uv[tri[:, 0]]
    r = a[:, 0] * b[:, 1] - b[:, 0] * a[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)[:, None]
    t = (e1 * b[:, 1:] - e2 * a[:, 1:]) / r; s = (e2 * a[:, :1] - e1 * b[:, :1]) / r; T = np.zeros_like(v); S = np.zeros_like(v)
    for k in range(3): np.add.at(T, tri[:, k], t); np.add.at(S, tri[:, k], s)
    T -= n * (T * n).sum(1, keepdims=True); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    g = np.where((np.cross(n, T) * S).sum(1) < 0, 1., -1.)   # Godot: V de la textura hacia abajo
    return np.concatenate([T, g[:, None]], 1).astype(np.float32)


def _parte(p, pre, campos):
    v, n, tri = np.asarray(p["v"], np.float32), np.asarray(p["n"], np.float32), np.asarray(p["tri"], np.int32)
    campos.update({pre + "v": v, pre + "n": n, pre + "idx": tri})
    if "uv" in p: campos[pre + "uv"] = p["uv"]; campos[pre + "t"] = p.get("t", tangentes(v, n, np.asarray(p["uv"], np.float32), tri))
    if "col" in p: campos[pre + "col"] = p["col"]


def guardar_pieza(nombre, partes, datos=None):
    """Pelo, cejas, barba, lentes, sombrero: modelado UNA vez sobre la cabeza del neutro con cara comun.
    partes: {nombre: dict(v, n, tri, uv, [col RGBA 0..1], [ancla, ancla_peso], [W N x 12], [formas {forma: v}])}
    Sin W va entera con el hueso Cabeza. Sin ancla se calcula sola con anclar(v)."""
    campos, dat = {}, dict(datos or {}); dat["partes"] = [k + "_" for k in partes]; dat["formas"] = sorted({f for p in partes.values() for f in p.get("formas", {})})
    for k, p in partes.items():
        pre = k + "_"; _parte(p, pre, campos); n = len(p["v"])
        a, w = (p["ancla"], p["ancla_peso"]) if "ancla" in p else anclar(np.asarray(p["v"]))
        campos[pre + "ancla"], campos[pre + "ancla_peso"] = np.asarray(a, np.int32).ravel(), np.asarray(w, np.float32).ravel()
        W = p.get("W")
        if W is None: W = np.zeros((n, 12)); W[:, 3] = 1
        campos[pre + "huesos"], campos[pre + "pesos"] = cuatro(np.asarray(W))
        for f in dat["formas"]: campos[pre + "forma_" + f] = np.asarray(p.get("formas", {}).get(f, p["v"]), np.float32) - np.asarray(p["v"], np.float32)
    formato.guardar(nombre, "pieza", campos, dat); print("pieza", nombre, {k: (len(p["v"]), len(p["tri"])) for k, p in partes.items()}, flush=True)


def guardar_prenda(nombre, cuerpo_, partes, datos):
    """Ropa, calzado, mochila: una malla por cuerpo -> piezas/<nombre>_<cuerpo>.res
    partes: {nombre: dict(v, n, tri, uv, [col], W N x 12)}; datos["tapado"] = qué piel esconde (ver LEEME.md)."""
    campos, dat = {}, dict(datos); dat["partes"] = [k + "_" for k in partes]
    for k, p in partes.items():
        pre = k + "_"; _parte(p, pre, campos); campos[pre + "huesos"], campos[pre + "pesos"] = cuatro(np.asarray(p["W"]))
    formato.guardar(f"{nombre}_{cuerpo_}", "prenda", campos, dat); print("prenda", nombre, cuerpo_, {k: (len(p["v"]), len(p["tri"])) for k, p in partes.items()}, flush=True)
