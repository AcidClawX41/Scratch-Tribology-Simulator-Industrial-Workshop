"""Pasa las armas y los brazos libres (THIRD-PARTY-NOTICES.md) al marco del modo asedio: cañón hacia -z, arriba +y, la
empuñadura en el origen, metros. Uso: python armas.py <carpeta de los originales> <app/siege/armas> <arma|brazos>
Hace falta bpy (Blender como módulo de Python): ver tools/blender/README.md.
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector

ROOT, OUT, WHAT = sys.argv[1], sys.argv[2], sys.argv[3]

# archivo, hacia dónde mira el cañón, escala, empuñadura (a lo largo, alto) en el original, piezas que se mueven, lo que sobra
GUNS = {
    "colt": ("oga/g/x_pistol/GLTF/Pistol.gltf", "+x", 1.0, (-0.048, 0.07),
             {"corredera": ["Pistol_Slide", "Pistol_Slide4"], "martillo": ["Pistol_Hammer"], "gatillo": ["Pistol_Trigger"],
              "cargador": ["Pistol_Magazine.001"]}, ["Pistol_Magazine"]),
    "revolver": ("oga/g/rev.blend", "+y", 1.0, (-0.073, -0.023), {}, []),
    "recortada": ("oga/g/x_dbs/Shotgun/doubleBarrelLow.blend", "+x", 0.135, (-2.09, -0.24), {}, []),
    "cerrojo": ("ph/a/bolt_action_rifle_7_62/bolt_action_rifle_7_62.gltf", "+x", 1.0, (-0.345, -0.03),
                {"corredera": ["bolt_action_rifle_7_62_bolt_a", "bolt_action_rifle_7_62_bolt_b"], "gatillo": ["bolt_action_rifle_7_62_trigger"]},
                ["bolt_action_rifle_7_62_bullet_54mm", "bolt_action_rifle_7_62_wrap"]),
    "subfusil": ("oga/g/sten.blend", "-y", 0.0091, (21.3, -3.6), {"cargador": ["Cube.002"]}, ["Cylinder.010", "Cylinder.011"]),
    "bombeo": ("oga/g/x_pump/Shotgun.blend", "+y", 0.86, (-0.323, 0.011), {}, []),
    "asalto": ("oga/g/x_ak/AK/GLTF/AK.gltf", "+x", 0.98, (0.001, 0.016),
               {"corredera": ["Bolt"], "cargador": ["Magazine.001"], "gatillo": ["Trigger"]}, ["Bullet", "BulletBox", "BulletFired", "Magazine"]),
}


def export(name):
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_image_format="JPEG", export_jpeg_quality=84, export_animations=False, export_skins=True)


def shrink(size):
    for i in bpy.data.images:
        if i.size[0] >= size:
            i.scale(size, size * i.size[1] // i.size[0])


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    objs[0].name = objs[0].data.name = name
    return objs[0]


def gun(name):
    f, muzzle, k, grip, parts, skip = GUNS[name]
    if f.endswith(".blend"):
        bpy.ops.wm.open_mainfile(filepath=f"{ROOT}/{f}")
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f"{ROOT}/{f}")
    axis, sign = "xyz".index(muzzle[1]), 1 if muzzle[0] == "+" else -1
    p = Vector((0, 0, grip[1]))
    p[axis] = grip[0]
    turn = {"+x": 90, "+y": 0, "-y": 180}[muzzle]
    # el centro de lado, por la caja de las piezas grandes
    side = 1 - axis
    ms = [o for o in bpy.data.objects if o.type == "MESH" and o.name not in skip and "scope" not in o.name]
    big = max(ms, key=lambda o: o.dimensions.length)
    xs = [(big.matrix_world @ Vector(c))[side] for c in big.bound_box]
    p[side] = (min(xs) + max(xs)) / 2
    m = Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(k, 4) @ Matrix.Translation(-p)
    keep = [o for o in bpy.data.objects if o.type == "MESH" and o.name not in skip and "scope" not in o.name]
    for o in keep:
        o.hide_set(False)
        w = o.matrix_world.copy()
        for mod in list(o.modifiers):
            if mod.type == "ARMATURE":
                o.modifiers.remove(mod)
        o.parent = None
        o.data = o.data.copy()
        o.data.transform(m @ w)
        o.matrix_world = Matrix.Identity(4)
        if (m @ w).determinant() < 0:
            o.data.flip_normals()
    for o in list(bpy.data.objects):
        if o not in keep:
            bpy.data.objects.remove(o)
    groups = {k2: [bpy.data.objects[n] for n in v] for k2, v in parts.items()}
    moved = [o for v in groups.values() for o in v]
    done = [join(v, k2) for k2, v in groups.items()]
    done.append(join([o for o in keep if o not in moved], "arma"))
    shrink(896)
    for o in done:
        if len(o.data.polygons) > 9000:
            d = o.modifiers.new("menos", "DECIMATE")
            d.ratio = 9000 / len(o.data.polygons)
    bpy.ops.object.select_all(action="DESELECT")
    for o in done:
        o.select_set(True)
    export(name)
    lo = [min((o.matrix_world @ Vector(c))[i] for o in done for c in o.bound_box) for i in range(3)]
    hi = [max((o.matrix_world @ Vector(c))[i] for o in done for c in o.bound_box) for i in range(3)]
    print("##", name, "Godot x %.3f…%.3f  y %.3f…%.3f  z %.3f…%.3f" % (lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))


def arms():
    """Los brazos de un soldado de Microsoft Rocketbox (MIT): del maniquí entero, solo lo que pesa en los brazos."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    d = "/home/user/microsoft/microsoft-rocketbox/Assets/Avatars/Professions/Military_Male_01"
    bpy.ops.import_scene.fbx(filepath=f"{d}/Export/Military_Male_01.fbx")
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    print("## huesos", [b.name for b in arm.data.bones if any(k in b.name for k in ("Arm", "Hand", "Finger", "Clav"))])
    keep = []
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        print("## malla", o.name, len(o.data.vertices), [m.name for m in o.data.materials], tuple(round(v, 3) for v in o.dimensions))
        good = {g.index for g in o.vertex_groups if any(k in g.name for k in ("UpperArm", "Forearm", "ForeArm", "Hand", "Finger"))}
        ok = [sum(g.weight for g in v.groups if g.group in good) > 0.55 for v in o.data.vertices]
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not ok[v.index]], context="VERTS")
        mats = {f2.material_index for f2 in bm.faces}
        n = len(bm.verts)
        bm.to_mesh(o.data)
        bm.free()
        print("## quedan", o.name, n, [o.data.materials[i].name for i in mats])
        if n > 200:
            keep.append(o)
        else:
            bpy.data.objects.remove(o)
    tex = f"{d}/Textures/"
    for o in keep:
        mt = bpy.data.materials.new("soldado")
        mt.use_nodes = True
        nt = mt.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.86
        for f, sock in (("sm002_body_color_acu.tga", "Base Color"), ("sm002_body_normal.tga", "Normal")):
            im = bpy.data.images.load(tex + f)
            im.scale(1024, 1024)
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = im
            if sock == "Normal":
                im.colorspace_settings.name = "Non-Color"
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nt.links.new(t.outputs[0], nm.inputs["Color"])
                nt.links.new(nm.outputs[0], bsdf.inputs["Normal"])
            else:
                nt.links.new(t.outputs[0], bsdf.inputs[sock])
        o.data.materials.clear()
        o.data.materials.append(mt)
        for p in o.data.polygons:
            p.material_index = 0
    bpy.ops.object.select_all(action="DESELECT")
    for o in keep + [arm]:
        o.select_set(True)
    export("brazos")


if WHAT == "brazos":
    arms()
else:
    gun(WHAT)
