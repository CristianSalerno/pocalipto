#!/bin/zsh
# ver.sh salida.png cuerpo|cara|todo malla.npz ... : arma una lámina con todas las vistas
A=${0:A:h}; /Applications/Blender.app/Contents/MacOS/Blender -b -P $A/ver.py -- "$@" 2>&1 | grep -E "Error|Traceback|line |FOTOS"
python3 - "$1" "$2" <<'PY'
import sys,glob,re,os
from PIL import Image
s,modo=sys.argv[1:3]
fs=glob.glob(s+".*.png"); k=lambda f:tuple(int(x) for x in re.findall(r"\.(\d+)\.(\d+)\.png$",f)[0])
fs.sort(key=k); filas={}
for f in fs: filas.setdefault(k(f)[0],[]).append(Image.open(f).convert("RGB"))
if modo=="todo": filas={0:[x[0] for x in filas.values()]}
w=max(sum(i.width for i in r) for r in filas.values()); h=sum(r[0].height for r in filas.values())
L=Image.new("RGB",(w,h)); y=0
for r in filas.values():
    x=0
    for i in r: L.paste(i,(x,y)); x+=i.width
    y+=r[0].height
L.save(s)
for f in fs: os.remove(f)
PY
