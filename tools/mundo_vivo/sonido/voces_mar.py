"""Voces del límite del mar (MS-09): los altavoces de las boyas. Con el locutor por código de tools/propaganda.
  python3 tools/mundo_vivo/sonido/voces_mar.py  -> assets/audio/mundo/mar/voz_<id>.ogg"""
import os
import sys

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(RAIZ, "tools", "propaganda"))
import locutor as L  # noqa: E402

L.FONEMAS.update({
    "leaving": "L IY1 V IH NG", "permission": "P ER M IH1 SH AH N", "denied": "D IH N AY1 D",
    "turn": "T ER1 N", "boat": "B OW1 T", "sea": "S IY1", "return": "R IH T ER1 N", "thank": "TH AE1 NG K",
    "ocean": "OW1 SH AH N", "closed": "K L OW1 Z D", "home": "HH OW1 M", "state": "S T EY1 T", "loves": "L AH1 V Z",
    "nothing": "N AH1 TH IH NG", "there": "DH EH R", "is": "IH Z", "out": "AW1 T", "around": "AH R AW1 N D",
    "current": "K ER1 AH N T", "swim": "S W IH1 M", "of": "AH V", "property": "P R AA1 P ER T IY",
})
TEXTOS = {
    "limite_1": "You are leaving the collective. Permission denied.",
    "limite_2": "Turn around, comrade. There is nothing out there.",
    "limite_3": "The current is property of the state. Thank you for your return.",
}
for k, (i, tx) in enumerate(TEXTOS.items()):
    L.guardar(os.path.join(RAIZ, "assets/audio/mundo/mar", "voz_%s.ogg" % i), L.radio_vieja(L.decir(tx, 104, 0.92, 1.0, 0.03, 0.12, 90 + k, 1.25), 90 + k))
    print(i)
