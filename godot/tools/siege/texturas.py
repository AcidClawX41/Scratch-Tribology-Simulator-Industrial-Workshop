"""Texturas del modo asedio desde Poly Haven (CC0): color, y normal (rojo y verde) con la rugosidad en el azul.
Uso: python texturas.py <carpeta de los originales> <app/siege/tex>. Necesita numpy y pillow."""
import glob
import sys

import numpy as np
from PIL import Image

ITEMS = {"yeso": "red_brick_plaster_patch_02", "ladrillo": "factory_brick", "suelo": "concrete_floor_worn_02", "hormigon": "concrete_wall_008",
         "tarima": "old_wooden_floor_02", "oxido": "rusty_metal_04", "damero": "metal_plate", "roble": "oak_wood_planks", "pino": "rough_wood",
         "barro": "brown_mud_leaves_01"}
SIZE = (1024, 1024)

for name, src in ITEMS.items():
    d = f"{sys.argv[1]}/{src}/textures"
    Image.open(glob.glob(d + "/*diff_1k.jpg")[0]).convert("RGB").resize(SIZE).save(f"{sys.argv[2]}/{name}_c.jpg", quality=84)
    n = np.asarray(Image.open(glob.glob(d + "/*nor_gl_1k.jpg")[0]).convert("RGB")).copy()
    rough = (glob.glob(d + "/*rough_1k.jpg") or glob.glob(d + "/*arm_1k.jpg"))[0]
    n[..., 2] = np.asarray(Image.open(rough).convert("RGB"))[..., 1]
    # sin submuestreo de color: los tres canales son datos
    Image.fromarray(n).resize(SIZE).save(f"{sys.argv[2]}/{name}_n.jpg", quality=86, subsampling=0)
