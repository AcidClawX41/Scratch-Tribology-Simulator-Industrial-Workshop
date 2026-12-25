"""Junta los muebles libres de Poly Haven (CC0) en .glb ligeros para el modo asedio.
Uso: python muebles.py <carpeta de los originales> <app/siege/muebles> <nombre>"""
import sys

import bpy

ROOT, OUT, NAME = sys.argv[1:4]
# original, caras como mucho, lado de las texturas
ITEMS = {
    "bidon": ("Barrel_01", 2500, 512), "caja_madera": ("wooden_crate_02", 2500, 512), "caja_municion": ("ammo_box", 2500, 512),
    "caja_vieja": ("old_military_crate", 2500, 512), "caja_militar": ("wooden_military_crate", 3000, 512),
    "estanteria": ("steel_frame_shelves_01", 2500, 512), "generador": ("portable_generator", 6000, 512),
    "radio": ("vintage_radio_transceiver", 6000, 512), "mesa": ("metal_office_desk", 3000, 512),
    "silla": ("painted_wooden_chair_01", 2000, 256), "herramientas": ("metal_tool_chest", 3000, 512),
    "tornillo": ("bench_vice_01", 3000, 256), "neumatico": ("old_tyre", 2000, 256), "granada": ("stick_grenade", 1800, 256),
    "lampara": ("caged_hanging_light", 2500, 256), "foco": ("industrial_wall_lamp", 2500, 256),
}
src, faces, size = ITEMS[NAME]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f"{ROOT}/{src}/{src}.gltf")
for o in [o for o in bpy.data.objects if o.name.startswith("Icosphere")]:
    bpy.data.objects.remove(o)
ms = [o for o in bpy.data.objects if o.type == "MESH"]
print("##", NAME, [(o.name, len(o.data.polygons), [round(v, 2) for v in o.dimensions]) for o in ms][:12])
total = sum(len(o.data.polygons) for o in ms)
for o in ms:
    if total > faces:
        m = o.modifiers.new("menos", "DECIMATE")
        m.ratio = faces / total
for i in bpy.data.images:
    if i.size[0] >= size:
        i.scale(size, size)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{NAME}.glb", export_format="GLB", use_selection=True, export_apply=True,
                          export_image_format="JPEG", export_jpeg_quality=82, export_animations=False)
