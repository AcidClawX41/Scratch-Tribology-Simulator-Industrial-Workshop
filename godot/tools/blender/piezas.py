"""Piezas básicas para modelar las máquinas del taller con Blender (bpy), sin abrir su ventana.

Todo se escribe en el marco de Godot (metros; +x a la derecha, +y arriba, +z hacia el operario); g() lo pasa al de
Blender y el exportador glTF lo devuelve al de Godot. Cada pieza lleva el nombre de su material («paint», «steel»…):
la escena de Godot pone los suyos por ese nombre. Las piezas se juntan por grupos (lo que se mueve junto).
"""
import math

import bpy  # antes que los demás: es el que los trae

import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

GROUPS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    GROUPS.clear()


def g(x, y, z):
    return Vector((x, -z, y))


def _material(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def _object(bm, mat, group, bevel=0.0, seg=2, angle=35.0):
    """Termina la malla: normales hacia fuera, cantos redondeados y sombreado suave salvo en las aristas vivas."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("pieza")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(_material(mat))
    ob = bpy.data.objects.new("pieza", me)
    bpy.context.scene.collection.objects.link(ob)
    if bevel > 0.0:
        m = ob.modifiers.new("canto", "BEVEL")
        m.width = bevel
        m.segments = seg
        m.limit_method = "ANGLE"
        m.angle_limit = math.radians(angle)
        m.use_clamp_overlap = True
        _apply(ob, m)
    if group is not None:
        GROUPS.setdefault(group, []).append(ob)
    return ob


def _apply(ob, mod):
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=mod.name)


def box(group, mat, a, b, bevel=0.0, seg=2):
    bm = bmesh.new()
    v = [bm.verts.new(g(x, y, z)) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([v[i] for i in f])
    return _object(bm, mat, group, bevel, seg)


def _axis(axis):
    """El marco de un eje: (dirección, u, v) en Godot."""
    return {"x": ((1, 0, 0), (0, 0, 1), (0, 1, 0)), "y": ((0, 1, 0), (1, 0, 0), (0, 0, 1)),
            "z": ((0, 0, 1), (1, 0, 0), (0, 1, 0))}[axis]


def _at(o, fr, s, u, v):
    d, a, b = fr
    return g(*[o[i] + d[i] * s + a[i] * u + b[i] * v for i in range(3)])


def _skin(rings, mat, group, closed=False, bevel=0.0, seg=2):
    """Une anillos de puntos (con las tapas de los extremos si no se cierra sobre sí)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(vs[0])
    pairs = list(zip(vs, vs[1:])) + ([(vs[-1], vs[0])] if closed else [])
    for a, b in pairs:
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if not closed:
        bm.faces.new(vs[0][::-1])
        bm.faces.new(vs[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    return _object(bm, mat, group, bevel, seg)


def turn(group, mat, axis, o, profile, sides=40):
    """Pieza torneada: profile = [(posición en el eje, radio)…] desde o; los radios 0 cierran."""
    fr = _axis(axis)
    rings = []
    for s, r in profile:
        r = max(r, 1e-5)
        rings.append([_at(o, fr, s, r * math.cos(math.tau * k / sides), r * math.sin(math.tau * k / sides)) for k in range(sides)])
    return _skin(rings, mat, group)


def cyl(group, mat, axis, o, s0, s1, r, c=0.0015, sides=32):
    """Cilindro con los cantos rotos c."""
    return turn(group, mat, axis, o, [(s0, r - c), (s0 + c, r), (s1 - c, r), (s1, r - c)], sides)


def _round_rect(w, h, r, seg):
    r = min(r, w / 2 - 1e-5, h / 2 - 1e-5)
    pts = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90.0 * k / seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def loft(group, mat, axis, sections, cap=0.008, seg=5, o=(0, 0, 0)):
    """Fundición: rectángulos redondeados [(s, cu, cv, ancho, alto, radio)…] a lo largo de un eje, con las tapas
    redondeadas cap. (u, v) es (z, y) en el eje x, (x, z) en el y y (x, y) en el z."""
    fr = _axis(axis)
    secs = [tuple(map(float, e)) for e in sections]
    if cap > 0.0:
        first, last = secs[0], secs[-1]
        up = 1.0 if last[0] > first[0] else -1.0

        def shrink(e, d, s):
            return (s, e[1], e[2], e[3] - 2 * d, e[4] - 2 * d, max(e[5] - d, 0.001))
        k = 1.0 - math.sqrt(0.5)
        head = [shrink(first, cap, first[0]), shrink(first, cap * k, first[0] + up * cap * k), (first[0] + up * cap,) + first[1:]]
        tail = [(last[0] - up * cap,) + last[1:], shrink(last, cap * k, last[0] - up * cap * k), shrink(last, cap, last[0])]
        secs = head + secs[1:-1] + tail
    rings = [[_at(o, fr, s, cu + u, cv + v) for u, v in _round_rect(w, h, r, seg)] for s, cu, cv, w, h, r in secs]
    return _skin(rings, mat, group)


def prism(group, mat, axis, poly, s0, s1, bevel=0.0, seg=2):
    """Perfil (polígono en (u, v) del eje, como en loft) estirado de s0 a s1."""
    fr = _axis(axis)
    return _skin([[_at((0, 0, 0), fr, s, u, v) for u, v in poly] for s in (s0, s1)], mat, group, bevel=bevel, seg=seg)


def tube(group, mat, pts, r, sides=12, smooth=6):
    """Tubo por una línea de puntos suavizada (brazos, mangueras, cables)."""
    p = [Vector(e) for e in pts]
    if smooth > 0 and len(p) > 2:
        ext = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
        out = []
        for i in range(1, len(ext) - 2):
            a, b, c, d = ext[i - 1:i + 3]
            for k in range(smooth):
                t = k / smooth
                out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        p = out + [p[-1]]
    t0 = (p[1] - p[0]).normalized()
    n = t0.cross(Vector((0, 1, 0)) if abs(t0.y) < 0.9 else Vector((1, 0, 0))).normalized()
    rings = []
    for i, c in enumerate(p):
        t = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        n = (n - t * n.dot(t)).normalized()
        b = t.cross(n)
        rings.append([g(*(c + (n * math.cos(math.tau * k / sides) + b * math.sin(math.tau * k / sides)) * r)) for k in range(sides)])
    return _skin(rings, mat, group)


def ring(group, mat, axis, o, radius, r, sides=40, tube_sides=10):
    """Aro (toro) alrededor de un eje."""
    fr = _axis(axis)
    rings = []
    for k in range(sides):
        a = math.tau * k / sides
        rings.append([_at(o, fr, r * math.sin(b), (radius + r * math.cos(b)) * math.cos(a), (radius + r * math.cos(b)) * math.sin(a))
                      for b in [math.tau * q / tube_sides for q in range(tube_sides)]])
    return _skin(rings, mat, group, closed=True)


def ball(group, mat, c, r, sides=20):
    return turn(group, mat, "y", c, [(-r * math.cos(math.pi * k / 10), r * math.sin(math.pi * k / 10)) for k in range(11)], sides)


def bolt(group, axis, c, r, h, out=1.0):
    """Tornillo Allen: la cabeza y su hueco oscuro; out dice hacia dónde mira en el eje."""
    turn(group, "steel_dark", axis, c, [(0.0, r), (out * h * 0.85, r), (out * h, r * 0.86)], 20)
    turn(group, "black", axis, c, [(out * h * 0.98, r * 0.5), (out * h * 1.02, r * 0.5)], 6)


def handwheel(group, axis, o, radius, r=0.007, out=1.0, spokes=3, grip=True):
    """Volante: el aro, los radios, el cubo y la empuñadura, que sale hacia out."""
    ring(group, "chrome", axis, o, radius, r)
    d, u, v = _axis(axis)
    turn(group, "steel_dark", axis, o, [(-0.016 * out, radius * 0.24), (0.016 * out, radius * 0.24), (0.020 * out, radius * 0.18)], 24)
    for k in range(spokes):
        a = math.tau * (k + 0.25) / spokes
        e = [u[i] * math.cos(a) + v[i] * math.sin(a) for i in range(3)]
        tube(group, "chrome", [[o[i] + e[i] * radius * 0.18 for i in range(3)], [o[i] + e[i] * radius for i in range(3)]], r * 0.75, 10, 0)
    if grip:
        a = math.tau * 0.25 / spokes
        c = [o[i] + (u[i] * math.cos(a) + v[i] * math.sin(a)) * radius for i in range(3)]
        turn(group, "black", axis, c, [(0.0, 0.005), (0.012 * out, 0.007), (0.035 * out, 0.0105), (0.058 * out, 0.0095), (0.064 * out, 0.005)], 16)


def lever(group, a, b, r=0.005, knob=0.012, mat="black"):
    """Palanca de a hasta b con su bola."""
    tube(group, "chrome", [a, b], r, 10, 0)
    ball(group, mat, b, knob, 16)


def cut(ob, *tools):
    """Resta de ob las piezas tools (que se crean sin grupo) y las borra."""
    for t in tools:
        m = ob.modifiers.new("hueco", "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.solver = "EXACT"
        m.object = t
        _apply(ob, m)
        bpy.data.objects.remove(t)
    return ob


def export(path, pivots=None):
    """Junta cada grupo en un objeto (con su origen en pivots) y escribe el .glb. Devuelve los triángulos de cada uno."""
    pivots = pivots or {}
    out = {}
    for name, obs in GROUPS.items():
        with bpy.context.temp_override(object=obs[0], active_object=obs[0], selected_objects=obs, selected_editable_objects=obs):
            bpy.ops.object.join()
        ob = obs[0]
        ob.name = name
        ob.data.name = name
        me = ob.data
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(38.0))
        w = ob.modifiers.new("normales", "WEIGHTED_NORMAL")
        w.keep_sharp = True
        _apply(ob, w)
        if name in pivots:
            c = g(*pivots[name])
            me.transform(Matrix.Translation(-c))
            ob.location = c
        me.calc_loop_triangles()
        out[name] = len(me.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_texcoords=False,
                              export_animations=False, export_materials="EXPORT", export_cameras=False, export_lights=False)
    return out
