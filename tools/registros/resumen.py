#!/usr/bin/env python3
"""Resume los registros que mandan los probadores (scripts/registro.gd).

    python3 tools/registros/resumen.py archivo.jsonl [otro.jsonl ...]
    python3 tools/registros/resumen.py carpeta/
"""
import json, sys
from collections import Counter
from pathlib import Path

archivos = []
for a in sys.argv[1:]:
    p = Path(a)
    archivos += sorted(p.rglob("*.jsonl")) if p.is_dir() else [p]
if not archivos:
    sys.exit(__doc__)

errores, muertes = Counter(), Counter()
for archivo in archivos:
    sucesos = []
    for linea in archivo.read_text(encoding="utf-8", errors="replace").splitlines():
        try:
            sucesos.append(json.loads(linea))
        except ValueError:
            pass  # la última línea puede quedar a medias si el juego se cerró de golpe
    if not sucesos:
        continue
    cuenta = Counter(s["tipo"] for s in sucesos)
    ini = next((s for s in sucesos if s["tipo"] == "sesion"), {})
    fotos = [s for s in sucesos if s["tipo"] == "foto" and "pos" in s]
    print(f"\n== {archivo.name}")
    print(f"   {ini.get('version')} · {ini.get('sistema')} {ini.get('sistema_version')} · {ini.get('grafica')} · {ini.get('ram_gb')} GB")
    print(f"   {sucesos[-1]['t'] / 60:.1f} min · {'cerrado bien' if cuenta['fin_sesion'] else 'SE CORTÓ (cierre de golpe)'}")
    if fotos:
        fps = sorted(f["fps"] for f in fotos)
        print(f"   fps: normal {fps[len(fps) // 2]}, peor tramo {fps[0]} · fotograma más lento {max(f['peor_ms'] for f in fotos):.0f} ms · tirones {sum(f['tirones'] for f in fotos)}")
        print(f"   llegó al día {max(f['dia'] for f in fotos)}")
    print("   " + " · ".join(f"{t} {cuenta[t]}" for t in ["partida_empieza", "tiro", "tiro_acierta", "infectado_muere", "herido", "fabricar", "construir", "dormir", "horda", "muerte", "ganada"] if cuenta[t]))
    acciones = Counter()
    for f in fotos:
        acciones.update(f.get("acciones", {}))
    if acciones:
        print("   lo que más usó: " + ", ".join(f"{a} {n}" for a, n in acciones.most_common(10)))
    por = "?"
    for s in sucesos:
        if s["tipo"] == "herido":
            por = s["por"]
        elif s["tipo"] == "partida_empieza":
            por = "hambre, sed, frío u otra cosa"
        elif s["tipo"] == "muerte":
            muertes[por] += 1
        elif s["tipo"] == "error" and s["clase"] != "aviso":
            errores[f"{s['donde']}  {s['que']}"] += 1
if muertes:
    print("\nÚltimo golpe antes de morir:", dict(muertes))
if errores:
    print("\nErrores (veces apuntado):")
    for e, n in errores.most_common(20):
        print(f"  {n}×  {e}")
