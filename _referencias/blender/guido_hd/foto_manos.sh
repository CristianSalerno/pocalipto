#!/bin/bash
cd "$(dirname "$0")"
B=/Applications/Blender.app/Contents/MacOS/Blender
f() { $B -b trabajo/guido.blend --python trabajo/foto_zona.py -- trabajo/mano_$1.png $2 $3 $4 $5 $6 2>&1 | grep Traceback -A5; }
f a 0.415 -0.01 0.78 0.34 60
f b 0.415 -0.01 0.78 0.34 150
f c -0.415 -0.01 0.78 0.34 -30
~/hunyuan3d/.venv/bin/python -c "
from PIL import Image
ims=[Image.open(f'trabajo/mano_{a}.png') for a in 'abc']
o=Image.new('RGB',(2100,700),'white')
for i,im in enumerate(ims): o.paste(im,(i*700,0),im)
o.save('trabajo/manos_ver.png')"
