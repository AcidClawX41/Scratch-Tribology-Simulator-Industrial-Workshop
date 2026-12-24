"""Taladro de columna del taller: base, columna con cremallera, mesa, cabezal y manetas (app/taller/mill3d/taladro.glb).

Las cotas que comparte con la escena (drill_3d.gd) son las de la ficha del ERLO TSAR-32: columna de Ø125 mm a 300 mm del
husillo, nariz del husillo a 1245 mm de la base, mesa de 400 × 420 mm y base de 492 × 655 mm. Lo demás (las formas de la
fundición y los mandos) es dibujo, sin marca.
Uso:  python taladro.py    (con el módulo bpy 5 instalado: pip install bpy)
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from piezas import (GROUPS, ball, bolt, box, cut, cyl, export, lever, loft, prism, reset, ring, tube, turn)  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../app/taller/mill3d/taladro.glb")
BASE = 0.06
COL_Z = -0.30
COL_R = 0.0625
HEAD = BASE + 1.245
HANDLES = (0.155, 1.52, -0.02)


def t_slot(x, y, z0, z1):
    """El hueco de una ranura en T de 18 mm a lo largo de z."""
    return prism(None, "slot", "z", [(x - 0.009, y + 0.01), (x - 0.009, y - 0.014), (x - 0.016, y - 0.014), (x - 0.016, y - 0.023),
                                     (x + 0.016, y - 0.023), (x + 0.016, y - 0.014), (x + 0.009, y - 0.014), (x + 0.009, y + 0.01)], z0, z1)


def fixed():
    f = "Fijo"
    zc = COL_Z - 0.10 + 0.3275
    base = loft(None, "cast", "y", [(0, 0, zc, 0.492, 0.655, 0.05), (0.022, 0, zc, 0.492, 0.655, 0.05), (0.030, 0, zc, 0.476, 0.639, 0.045), (BASE, 0, zc, 0.470, 0.633, 0.045)], 0.004, 6)
    cut(base, t_slot(-0.09, BASE, -0.10, 0.40), t_slot(0.09, BASE, -0.10, 0.40))
    GROUPS.setdefault(f, []).append(base)
    for x in (-0.20, 0.20):
        for z in (-0.36, 0.215):
            bolt(f, "y", (x, BASE - 0.002, z), 0.014, 0.018)
    # el pie de la columna, la columna rectificada y su cremallera
    turn(f, "paint", "y", (0, 0, COL_Z), [(BASE - 0.002, 0.092), (BASE + 0.012, 0.092), (BASE + 0.022, 0.080), (BASE + 0.10, 0.076), (BASE + 0.108, 0.070)], 48)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        bolt(f, "y", (0.083 * math.cos(a), BASE + 0.008, COL_Z + 0.083 * math.sin(a)), 0.008, 0.012)
    turn(f, "steel", "y", (0, 0, COL_Z), [(BASE + 0.10, COL_R), (1.40, COL_R)], 56)
    teeth = [(-COL_R + 0.004, 0.20)]
    n = 110
    for k in range(n):
        y = 0.20 + 1.10 * k / n
        teeth += [(-COL_R - 0.006, y + 0.001), (-COL_R - 0.011, y + 0.0035), (-COL_R - 0.011, y + 0.0065), (-COL_R - 0.006, y + 0.009)]
    teeth += [(-COL_R + 0.004, 1.30)]
    prism(f, "steel_dark", "z", teeth, COL_Z - 0.011, COL_Z + 0.011)
    _head(f)


def _head(f):
    y = HEAD
    # la caña y su camisa, la caja de velocidades (con el morro redondeado) y la tapa de las poleas
    turn(f, "cast", "y", (0, 0, 0), [(y, 0.052), (y + 0.004, 0.058), (y + 0.05, 0.058), (y + 0.075, 0.070), (y + 0.09, 0.070)], 48)
    loft(f, "paint", "z", [(-0.435, 0, 1.545, 0.235, 0.32, 0.05), (-0.40, 0, 1.545, 0.262, 0.345, 0.05), (-0.10, 0, 1.545, 0.262, 0.345, 0.045),
                           (0.045, 0, 1.55, 0.250, 0.335, 0.045), (0.105, 0, 1.56, 0.215, 0.30, 0.045)], 0.012, 6)
    for s in (-1, 1):
        for yy in (1.44, 1.50):
            bolt(f, "x", (0.129 * s, yy, COL_Z + 0.02), 0.009, 0.010, s)
        lever(f, (0.129 * s, 1.40, COL_Z + 0.02), (0.185 * s, 1.385, COL_Z + 0.03), 0.006, 0.011)
    zc, d = -0.235, 0.70
    loft(f, "black", "y", [(1.708, 0, zc, 0.262, d - 0.03, 0.12), (1.724, 0, zc, 0.262, d - 0.03, 0.12)], 0.0, 8)
    loft(f, "paint_light", "y", [(1.720, 0, zc, 0.292, d, 0.138), (1.835, 0, zc, 0.292, d, 0.138), (1.868, 0, zc, 0.255, d - 0.04, 0.12)], 0.016, 10)
    for k in range(6):
        box(f, "black", (-0.06, 1.8665, zc - 0.10 + 0.032 * k), (0.06, 1.8695, zc - 0.088 + 0.032 * k), 0.002, 1)
    box(f, "steel_dark", (0.142, 1.765, -0.30), (0.150, 1.800, -0.24), 0.003)
    ball(f, "black", (0.0, 1.874, 0.045), 0.013)
    # el motor, colgado detrás de la columna, con sus aletas y la caja de bornes
    m = (0, 0, -0.505)
    turn(f, "paint_dark", "y", m, [(1.40, 0.045), (1.404, 0.070), (1.425, 0.080), (1.47, 0.080), (1.472, 0.074), (1.675, 0.074), (1.677, 0.084), (1.715, 0.084)], 44)
    for k in range(24):
        a = math.tau * k / 24
        c, s = math.cos(a), math.sin(a)
        poly = [(c * 0.072 - s * 0.0016, m[2] + s * 0.072 + c * 0.0016), (c * 0.086 - s * 0.001, m[2] + s * 0.086 + c * 0.001),
                (c * 0.086 + s * 0.001, m[2] + s * 0.086 - c * 0.001), (c * 0.072 + s * 0.0016, m[2] + s * 0.072 - c * 0.0016)]
        prism(f, "paint_dark", "y", poly, 1.476, 1.672)
    box(f, "paint_dark", (-0.125, 1.53, m[2] - 0.04), (-0.068, 1.62, m[2] + 0.04), 0.006)
    tube(f, "black", [(-0.10, 1.535, m[2]), (-0.12, 1.45, m[2] + 0.02), (-0.10, 1.38, -0.42), (-0.075, 1.20, COL_Z - 0.02), (-0.075, 0.60, COL_Z - 0.02), (-0.09, 0.12, COL_Z - 0.04)], 0.0065, 10)
    # el frente: la tabla de velocidades, los dos selectores y la botonera con la seta de emergencia
    box(f, "label", (-0.092, 1.655, 0.1005), (0.092, 1.690, 0.1075), 0.001, 1)
    for k in range(8):
        box(f, "black", (-0.083 + 0.022 * k, 1.660, 0.107), (-0.070 + 0.022 * k, 1.685, 0.1079))
    for x in (0.012, 0.070):
        turn(f, "chrome", "z", (x, 1.600, 0), [(0.10, 0.024), (0.110, 0.024), (0.112, 0.021)], 36)
        turn(f, "black", "z", (x, 1.600, 0), [(0.110, 0.0175), (0.128, 0.0165), (0.131, 0.013)], 28)
        box(f, "black", (x - 0.0045, 1.578, 0.112), (x + 0.0045, 1.630, 0.136), 0.003)
        box(f, "label", (x - 0.001, 1.612, 0.1355), (x + 0.001, 1.628, 0.1368))
    box(f, "paint_dark", (-0.095, 1.445, 0.10), (-0.025, 1.640, 0.118), 0.005)
    turn(f, "yellow", "z", (-0.060, 1.610, 0), [(0.117, 0.024), (0.1195, 0.024)], 32)
    turn(f, "red", "z", (-0.060, 1.610, 0), [(0.119, 0.010), (0.128, 0.010), (0.129, 0.0175), (0.138, 0.0175), (0.142, 0.012)], 28)
    for yy, c in ((1.560, "green"), (1.520, "black"), (1.478, "steel_dark")):
        turn(f, "chrome", "z", (-0.060, yy, 0), [(0.117, 0.0135), (0.121, 0.0135), (0.122, 0.0115)], 24)
        turn(f, c, "z", (-0.060, yy, 0), [(0.120, 0.0095), (0.127, 0.0095), (0.128, 0.008)], 24)
    # el tope de profundidad: la varilla con su tuerca, junto a la caña
    cyl(f, "chrome", "y", (0.060, 0, 0.088), 1.345, 1.50, 0.005, 0.001, 14)
    cyl(f, "steel_dark", "y", (0.060, 0, 0.088), 1.375, 1.390, 0.013, 0.002, 20)
    box(f, "steel_dark", (0.045, 1.490, 0.078), (0.075, 1.506, 0.118), 0.003)
    # el cubo de las manetas con el dial de la profundidad
    turn(f, "cast", "x", (0, HANDLES[1], HANDLES[2]), [(0.128, 0.056), (0.138, 0.056), (0.140, 0.052)], 44)
    turn(f, "chrome", "x", (0, HANDLES[1], HANDLES[2]), [(0.138, 0.050), (0.148, 0.050), (0.150, 0.047)], 48)
    for k in range(40):
        a = math.tau * k / 40
        c, s = math.cos(a), math.sin(a)
        r0 = 0.041 if k % 5 else 0.036
        z, yy = HANDLES[2], HANDLES[1]
        n = (-s * 0.0006, c * 0.0006)
        prism(f, "black", "x", [(z + c * r0 + n[0], yy + s * r0 + n[1]), (z + c * 0.046 + n[0], yy + s * 0.046 + n[1]),
                                (z + c * 0.046 - n[0], yy + s * 0.046 - n[1]), (z + c * r0 - n[0], yy + s * r0 - n[1])], 0.1495, 0.1503)
    # la lámpara, debajo del cabezal
    tube(f, "chrome", [(-0.11, 1.42, 0.02), (-0.165, 1.40, 0.07), (-0.165, 1.355, 0.12), (-0.135, 1.335, 0.125)], 0.0055, 10)
    turn(f, "paint_dark", "y", (-0.133, 0, 0.122), [(1.352, 0.010), (1.342, 0.018), (1.312, 0.031), (1.309, 0.031), (1.311, 0.028)], 28)
    turn(f, "lamp", "y", (-0.133, 0, 0.122), [(1.3115, 0.0275), (1.3105, 0.0275)], 28)


def handles():
    h = "Manetas"
    x, y, z = HANDLES
    turn(h, "steel_dark", "x", HANDLES, [(-0.006, 0.030), (0.040, 0.030), (0.046, 0.024), (0.052, 0.010)], 36)
    for k in range(3):
        a = math.tau * k / 3
        d = (0.0, math.cos(a), math.sin(a))
        p0 = (x + 0.022, y + d[1] * 0.020, z + d[2] * 0.020)
        p1 = (x + 0.055, y + d[1] * 0.185, z + d[2] * 0.185)
        tube(h, "chrome", [p0, p1], 0.0065, 14, 0)
        ball(h, "black", (x + 0.057, y + d[1] * 0.197, z + d[2] * 0.197), 0.0175)


def table():
    """La mesa en su marco: la cara de arriba en y = 0 y el husillo en x = z = 0."""
    t = "Mesa"
    top = loft(None, "table", "y", [(-0.030, 0, 0, 0.392, 0.412, 0.014), (0.0, 0, 0, 0.400, 0.420, 0.018)], 0.0015, 4)
    ch = loft(None, "slot", "y", [(-0.006, 0, 0, 0.372, 0.392, 0.012), (0.01, 0, 0, 0.372, 0.392, 0.012)], 0.0, 4)
    cut(ch, loft(None, "slot", "y", [(-0.02, 0, 0, 0.350, 0.370, 0.010), (0.02, 0, 0, 0.350, 0.370, 0.010)], 0.0, 4))
    cut(top, ch, t_slot(-0.08, 0.0, -0.3, 0.3), t_slot(0.08, 0.0, -0.3, 0.3))
    GROUPS.setdefault(t, []).append(top)
    for x in (-0.08, 0.08):  # el fondo de las ranuras, en sombra
        box(t, "slot", (x - 0.0155, -0.0228, -0.2085), (x + 0.0155, -0.0145, 0.2085))
    # las costillas de abajo, el brazo y la abrazadera de la columna, con su manivela y las palancas de apriete
    loft(t, "paint", "z", [(-0.27, 0, -0.078, 0.105, 0.085, 0.02), (-0.18, 0, -0.072, 0.125, 0.075, 0.02), (0.02, 0, -0.052, 0.15, 0.046, 0.015), (0.10, 0, -0.045, 0.11, 0.032, 0.012)], 0.006, 5)
    for s in (-1, 1):
        prism(t, "paint", "z", [(0.05 * s, -0.029), (0.17 * s, -0.029), (0.165 * s, -0.038), (0.06 * s, -0.066)], -0.030, -0.018, 0.002)
        prism(t, "paint", "z", [(0.04 * s, -0.029), (0.15 * s, -0.029), (0.145 * s, -0.036), (0.05 * s, -0.050)], 0.070, 0.082, 0.002)
    turn(t, "paint", "y", (0, 0, COL_Z), [(-0.145, COL_R + 0.016), (-0.140, COL_R + 0.022), (-0.025, COL_R + 0.022), (-0.020, COL_R + 0.016)], 52)
    box(t, "paint", (-0.030, -0.138, COL_Z - 0.115), (0.030, -0.027, COL_Z - 0.06), 0.006)
    box(t, "black", (-0.0025, -0.1385, COL_Z - 0.1155), (0.0025, -0.0265, COL_Z - 0.075))
    for yy in (-0.112, -0.053):
        cyl(t, "steel_dark", "x", (0, yy, COL_Z - 0.098), -0.040, 0.040, 0.009, 0.001, 18)
        lever(t, (0.040, yy, COL_Z - 0.098), (0.085, yy + 0.030, COL_Z - 0.115), 0.005, 0.010)
    box(t, "paint", (-COL_R - 0.052, -0.128, COL_Z - 0.032), (-COL_R - 0.004, -0.042, COL_Z + 0.032), 0.010)
    turn(t, "steel_dark", "x", (0, -0.085, COL_Z), [(-0.112, 0.018), (-0.128, 0.018), (-0.130, 0.014)], 28)
    tube(t, "steel_dark", [(-0.128, -0.085, COL_Z), (-0.134, -0.165, COL_Z + 0.045)], 0.0075, 12, 0)
    turn(t, "black", "x", (0, -0.165, COL_Z + 0.045), [(-0.134, 0.007), (-0.145, 0.009), (-0.185, 0.012), (-0.212, 0.010), (-0.217, 0.005)], 18)


reset()
fixed()
handles()
table()
print("taladro:", export(os.path.normpath(OUT), {"Manetas": HANDLES}))
