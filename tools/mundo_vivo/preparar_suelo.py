"""Arma las texturas del suelo del campo a partir de las bajadas de Poly Haven (CC0).
Deja dos tiras de 8 cuadros de 1024 (Godot las lee como "Texture2DArray", una capa por cuadro):
  assets/mundo/suelo/suelo_color.jpg    color
  assets/mundo/suelo/suelo_relieve.jpg  relieve: rojo y verde = mapa de normales (el azul se calcula), azul = aspereza
y el asfalto de las carreteras aparte (asfalto_color.jpg, asfalto_relieve.jpg).
El orden de las capas es el de CAPAS (lo usa shaders/suelo.gdshader).
uso: python3 tools/mundo_vivo/bajar_polyhaven.py <ids>  y luego  python3 tools/mundo_vivo/preparar_suelo.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ORIGEN = Path.home() / "texturas_libres" / "polyhaven"
SALIDA = Path(__file__).resolve().parents[2] / "assets" / "mundo" / "suelo"
TAM = 1024
# (id de Poly Haven, brillo, saturación[, tinte rgb]): los ajustes igualan las capas para que mezclen bien.
# El pasto de Poly Haven es otoñal (naranja): el tinte lo lleva a verde de verano (Pablo: "quedó amarillento").
CAPAS = [
    ("leafy_grass", 0.88, 0.95, (0.86, 0.98, 0.68)),  # 0 pasto
    ("forrest_ground_01", 1.0, 1.1, (0.95, 1.0, 0.85)),  # 1 pasto seco
    ("forest_ground_04", 1.05, 1.0),    # 2 tierra
    ("mud_forest", 1.45, 0.9),          # 3 suelo de bosque
    ("sand_01", 0.95, 1.0),             # 4 arena y barro de orilla
    ("dry_ground_rocks", 0.9, 0.85),    # 5 secarral
    ("gravel_ground_01", 0.95, 0.9),    # 6 grava
    ("rock_face_03", 0.85, 0.7),        # 7 roca
]


def cargar(idn: str, mapa: str) -> np.ndarray:
    return np.asarray(Image.open(ORIGEN / idn / f"{mapa}.jpg").convert("RGB").resize((TAM, TAM), Image.LANCZOS)).astype(np.float32) / 255.0


def ajustar(color: np.ndarray, brillo: float, saturacion: float) -> np.ndarray:
    gris = color.mean(axis=2, keepdims=True)
    return np.clip((gris + (color - gris) * saturacion) * brillo, 0, 1)


def guardar(nombre: str, cuadros: list) -> None:
    tira = np.concatenate(cuadros, axis=1)
    # JPG de buena calidad: pesa 8 veces menos que PNG en el disco (en la tarjeta de video, Godot lo comprime aparte)
    Image.fromarray((tira * 255 + 0.5).astype(np.uint8), "RGB").save(SALIDA / nombre, quality=93, subsampling=0)
    print(nombre, tira.shape)


if __name__ == "__main__":
    SALIDA.mkdir(parents=True, exist_ok=True)
    colores, relieves = [], []
    for idn, brillo, sat, *tinte in CAPAS:
        color = ajustar(cargar(idn, "diff"), brillo, sat)
        if tinte:
            color = np.clip(color * np.array(tinte[0], np.float32), 0, 1)
        colores.append(color)
        relieves.append(np.concatenate([cargar(idn, "nor_gl")[:, :, :2], cargar(idn, "rough")[:, :, :1]], axis=2))
    guardar("suelo_color.jpg", colores)
    guardar("suelo_relieve.jpg", relieves)
    guardar("asfalto_color.jpg", [ajustar(cargar("asphalt_02", "diff"), 0.8, 0.8)])
    guardar("asfalto_relieve.jpg", [np.concatenate([cargar("asphalt_02", "nor_gl")[:, :, :2], cargar("asphalt_02", "rough")[:, :, :1]], axis=2)])
