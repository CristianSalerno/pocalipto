"""Triángulos por pieza de un .glb: python3 cuenta.py hatch"""
import json, struct, sys, os
d = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/vehiculos/nuevos", sys.argv[1] + ".glb"), "rb").read()
j = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
r = sorted(((sum(j["accessors"][p["indices"]]["count"] // 3 for p in j["meshes"][o["mesh"]]["primitives"]), o["name"]) for o in j["nodes"] if "mesh" in o), reverse=True)
print("total", sum(a for a, _ in r)); print(" ".join("%s:%d" % (b, a) for a, b in r))
