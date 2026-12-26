#!/bin/zsh
# Pruebas del online con varias copias sin ventana:  tools/pruebas_online/correr.sh base   (o rivales, gente, vehiculos, bicis, empujar)
# Toma UN turno de con_godot.sh (si existe) y dentro abre todas las copias.
cd "$(dirname "$0")/../.."
T=../_cierre/con_godot.sh
[[ -x $T ]] || T=env
for cual in "$@"; do $T python3 -B tools/pruebas_online/$cual.py || mal=1; done
exit ${mal:-0}
