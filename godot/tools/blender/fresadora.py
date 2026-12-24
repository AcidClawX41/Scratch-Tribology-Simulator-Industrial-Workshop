"""Fresadora vertical de torreta del taller: la fundición, los volantes y los mandos (app/taller/mill3d/fresadora.glb).

Las cotas que comparte con la escena (mill_3d.gd) son las de la ficha de la Lagun FTV 2: mesa de 1406 × 254 mm con tres
ranuras en T de 16 mm cada 63 mm y caña de Ø85,7 mm. Lo demás (proporciones de la fundición y mandos) es dibujo, sin marca.
Uso:  python fresadora.py    (con el módulo bpy 5 instalado: pip install bpy)
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from piezas import (ball, bolt, box, cyl, export, handwheel, lever, loft, prism, reset, ring, tube, turn)  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../app/taller/mill3d/fresadora.glb")
TABLE_Y = 0.96
HEAD = 1.30
CZ = -0.57  # el centro de la columna


def fixed():
    f = "Fijo"
    # la bancada, con el reborde que recoge la taladrina, y sus pies
    loft(f, "paint", "y", [(0.012, 0, -0.26, 0.74, 1.10, 0.09), (0.07, 0, -0.26, 0.74, 1.10, 0.09), (0.10, 0, -0.27, 0.68, 1.03, 0.08), (0.115, 0, -0.27, 0.66, 1.0, 0.08)])
    for x in (-0.31, 0.31):
        for z in (-0.72, 0.21):
            cyl(f, "steel_dark", "y", (x, 0, z), 0.0, 0.016, 0.035)
            bolt(f, "y", (x, 0.085, z), 0.016, 0.026)
    # la columna: se estrecha hacia arriba, con la puerta de los relés y sus rejillas
    loft(f, "paint", "y", [(0.10, 0, CZ - 0.02, 0.56, 0.54, 0.07), (0.17, 0, CZ - 0.01, 0.47, 0.47, 0.06), (0.60, 0, CZ, 0.43, 0.43, 0.055),
                           (1.24, 0, CZ + 0.005, 0.40, 0.41, 0.05), (1.33, 0, CZ + 0.005, 0.44, 0.44, 0.10)], 0.01, 6)
    for s in (-1, 1):
        x = 0.219 * s
        box(f, "paint_dark", (x - 0.004, 0.36, CZ - 0.13), (x + 0.004, 0.80, CZ + 0.12), 0.003)
        box(f, "paint", (x - 0.007, 0.37, CZ - 0.12), (x + 0.007, 0.79, CZ + 0.11), 0.004)
        for k in range(7):
            box(f, "black", (x - 0.0085, 0.43 + 0.022 * k, CZ - 0.085), (x + 0.0085, 0.438 + 0.022 * k, CZ + 0.075))
        for y in (0.40, 0.76):
            for z in (CZ - 0.10, CZ + 0.09):
                bolt(f, "x", (x + 0.006 * s, y, z), 0.006, 0.005, s)
    # las guías verticales de la consola: cola de milano rectificada
    prism(f, "steel", "y", [(-0.10, -0.372), (-0.13, -0.334), (0.13, -0.334), (0.10, -0.372)], 0.13, 1.27, 0.002)
    box(f, "slot", (-0.028, 0.13, -0.3338), (0.028, 1.265, -0.3332))
    # la torreta, sus tornillos y el carnero con sus guías
    turn(f, "cast", "y", (0, 0, CZ + 0.005), [(1.325, 0.205), (1.375, 0.205), (1.382, 0.198), (1.390, 0.185), (1.42, 0.185)], 56)
    for x, z in ((-0.155, -0.10), (0.155, -0.10), (-0.155, 0.10), (0.155, 0.10)):
        bolt(f, "y", (x, 1.38, CZ + z), 0.013, 0.02)
    prism(f, "steel", "z", [(-0.135, 1.418), (-0.10, 1.462), (0.10, 1.462), (0.135, 1.418)], -0.98, -0.20, 0.002)
    loft(f, "paint", "z", [(-1.0, 0, 1.52, 0.23, 0.14, 0.05), (-0.96, 0, 1.52, 0.27, 0.165, 0.055), (-0.40, 0, 1.52, 0.27, 0.165, 0.055),
                           (-0.24, 0, 1.52, 0.25, 0.20, 0.09), (-0.185, 0, 1.52, 0.25, 0.25, 0.124)], 0.01, 6)
    handwheel(f, "x", (0.165, 1.50, -0.66), 0.05, 0.006, 1.0, 3)
    cyl(f, "steel_dark", "x", (0, 1.50, -0.66), 0.12, 0.165, 0.012)
    for z in (-0.52, -0.42):
        lever(f, (0.13, 1.44, z), (0.20, 1.40, z), 0.005, 0.010)
    # la rótula del cabezal, con su escala de grados
    turn(f, "cast", "z", (0, 1.52, 0), [(-0.19, 0.128), (-0.158, 0.128), (-0.154, 0.124)], 56)
    turn(f, "chrome", "z", (0, 1.52, 0), [(-0.172, 0.1295), (-0.163, 0.1295)], 56)
    _head(f)
    _console(f)


def _head(f):
    # el cuerpo: la camisa de la caña abajo, la caja de avances y la de poleas, redondeada hacia atrás
    loft(f, "paint", "y", [(HEAD, 0, 0, 0.150, 0.150, 0.0745), (HEAD + 0.055, 0, 0, 0.158, 0.158, 0.078), (HEAD + 0.10, 0, -0.012, 0.19, 0.205, 0.07),
                           (HEAD + 0.13, 0, -0.022, 0.215, 0.255, 0.06), (HEAD + 0.30, 0, -0.022, 0.215, 0.255, 0.06), (HEAD + 0.325, 0, -0.024, 0.20, 0.24, 0.06)], 0.006, 7)
    turn(f, "steel", "y", (0, HEAD, 0), [(-0.012, 0.047), (-0.012, 0.060), (-0.002, 0.066), (0.004, 0.066)], 48)
    loft(f, "black", "y", [(HEAD + 0.318, 0, -0.06, 0.232, 0.33, 0.11), (HEAD + 0.33, 0, -0.06, 0.232, 0.33, 0.11)], 0.0, 8)
    loft(f, "paint", "y", [(HEAD + 0.326, 0, -0.06, 0.262, 0.37, 0.128), (HEAD + 0.40, 0, -0.06, 0.262, 0.37, 0.128), (HEAD + 0.425, 0, -0.06, 0.24, 0.345, 0.118)], 0.012, 9)
    loft(f, "black", "y", [(HEAD + 0.423, 0, -0.06, 0.222, 0.325, 0.11), (HEAD + 0.429, 0, -0.06, 0.222, 0.325, 0.11)], 0.0, 8)
    loft(f, "paint_dark", "y", [(HEAD + 0.427, 0, -0.06, 0.24, 0.345, 0.118), (HEAD + 0.455, 0, -0.06, 0.24, 0.345, 0.118)], 0.008, 9)
    # el motor: carcasa con aletas, caja de bornes y la tapa del ventilador
    m, y0 = (0, 0, -0.135), HEAD + 0.455
    turn(f, "paint_dark", "y", m, [(y0, 0.075), (y0 + 0.012, 0.097), (y0 + 0.03, 0.097), (y0 + 0.032, 0.086), (y0 + 0.225, 0.086), (y0 + 0.227, 0.092),
                                   (y0 + 0.275, 0.092), (y0 + 0.292, 0.080), (y0 + 0.296, 0.05)], 48)
    for k in range(28):
        a = math.tau * k / 28
        c, s = math.cos(a), math.sin(a)
        n = (-s * 0.0016, c * 0.0016)
        poly = [(m[0] + c * 0.084 + n[0], m[2] + s * 0.084 + n[1]), (m[0] + c * 0.099 + n[0] * 0.6, m[2] + s * 0.099 + n[1] * 0.6),
                (m[0] + c * 0.099 - n[0] * 0.6, m[2] + s * 0.099 - n[1] * 0.6), (m[0] + c * 0.084 - n[0], m[2] + s * 0.084 - n[1])]
        prism(f, "paint_dark", "y", poly, y0 + 0.036, y0 + 0.220)
    for k in range(5):
        ring(f, "black", "y", (m[0], y0 + 0.2965, m[2]), 0.012 + 0.009 * k, 0.0014, 32, 6)
    box(f, "paint_dark", (0.075, y0 + 0.07, m[2] - 0.045), (0.128, y0 + 0.165, m[2] + 0.045), 0.006)
    tube(f, "black", [(0.10, y0 + 0.07, m[2] - 0.02), (0.13, y0 - 0.02, m[2] - 0.09), (0.12, y0 - 0.16, -0.30), (0.09, 1.60, -0.42)], 0.007, 10)
    # la barra de tiro con su tapa y el freno del husillo
    turn(f, "steel_dark", "y", (0, 0, 0.03), [(y0 - 0.002, 0.040), (y0 + 0.02, 0.040), (y0 + 0.03, 0.030), (y0 + 0.058, 0.030), (y0 + 0.062, 0.026)], 32)
    turn(f, "chrome", "y", (0, 0, 0.03), [(y0 + 0.062, 0.012), (y0 + 0.085, 0.012), (y0 + 0.087, 0.010)], 6)
    lever(f, (-0.12, HEAD + 0.375, 0.03), (-0.20, HEAD + 0.40, 0.055), 0.005, 0.011)
    # el variador de velocidad: el volante de delante y su ventanilla
    cyl(f, "steel_dark", "z", (0, HEAD + 0.375, 0), 0.12, 0.137, 0.026)
    handwheel(f, "z", (0, HEAD + 0.375, 0.146), 0.042, 0.006, 1.0, 3)
    box(f, "black", (-0.095, HEAD + 0.352, 0.076), (-0.048, HEAD + 0.40, 0.124), 0.003)
    # el tope de profundidad de delante: varilla roscada, tuerca moleteada y escala
    box(f, "steel", (0.030, HEAD + 0.075, 0.074), (0.052, HEAD + 0.285, 0.109), 0.002)
    for k in range(20):
        box(f, "black", (0.044 if k % 5 else 0.038, HEAD + 0.084 + 0.010 * k, 0.1088), (0.0515, HEAD + 0.0850 + 0.010 * k, 0.1094))
    cyl(f, "chrome", "y", (0.012, 0, 0.114), HEAD + 0.07, HEAD + 0.29, 0.0055, 0.001, 16)
    cyl(f, "steel_dark", "y", (0.012, 0, 0.114), HEAD + 0.12, HEAD + 0.138, 0.015, 0.002, 24)
    box(f, "steel_dark", (0.0, HEAD + 0.062, 0.07), (0.056, HEAD + 0.078, 0.124), 0.003)
    box(f, "steel_dark", (0.0, HEAD + 0.282, 0.09), (0.056, HEAD + 0.297, 0.124), 0.003)
    # el avance fino (delante, a la izquierda), el embrague y la maneta de la caña (a la derecha)
    cyl(f, "steel_dark", "z", (-0.06, HEAD + 0.165, 0), 0.095, 0.128, 0.022)
    handwheel(f, "z", (-0.06, HEAD + 0.165, 0.136), 0.045, 0.006, 1.0, 3)
    lever(f, (-0.105, HEAD + 0.215, 0.04), (-0.165, HEAD + 0.235, 0.075), 0.0045, 0.010)
    lever(f, (-0.105, HEAD + 0.27, -0.02), (-0.170, HEAD + 0.255, 0.01), 0.0045, 0.010, "red")
    turn(f, "steel_dark", "x", (0, HEAD + 0.165, 0.0), [(0.10, 0.040), (0.128, 0.040), (0.132, 0.034), (0.150, 0.024), (0.165, 0.024), (0.168, 0.020)], 36)
    lever(f, (0.155, HEAD + 0.165, 0.0), (0.185, HEAD + 0.115, 0.185), 0.0065, 0.015)
    for x, y, z in ((0.108, 0.285, 0.055), (0.108, 0.285, -0.09), (0.108, 0.075 + 0.07, 0.07), (0.108, 0.145, -0.09)):
        bolt(f, "x", (x - 0.002, HEAD + y, z), 0.007, 0.007)


def _console(f):
    """El brazo con el visualizador de cotas y la botonera (los números los escribe la escena) y la lámpara."""
    tube(f, "paint_dark", [(-0.17, 1.20, CZ + 0.05), (-0.36, 1.24, CZ + 0.10), (-0.50, 1.34, -0.30), (-0.52, 1.40, -0.12)], 0.016, 14)
    cyl(f, "steel_dark", "x", (0, 1.20, CZ + 0.05), -0.225, -0.19, 0.036)
    box(f, "paint_dark", (-0.68, 1.40, -0.115), (-0.36, 1.60, -0.055), 0.008)
    box(f, "screen", (-0.665, 1.455, -0.0555), (-0.46, 1.585, -0.0540))
    for i in range(3):
        for j in range(4):
            box(f, "label", (-0.444 + 0.024 * i, 1.468 + 0.027 * j, -0.056), (-0.426 + 0.024 * i, 1.488 + 0.027 * j, -0.0515), 0.0015, 1)
    box(f, "paint_dark", (-0.60, 1.21, -0.115), (-0.44, 1.392, -0.045), 0.008)
    box(f, "label", (-0.592, 1.218, -0.0455), (-0.448, 1.384, -0.0438))
    turn(f, "yellow", "z", (-0.555, 1.345, 0), [(-0.044, 0.024), (-0.0415, 0.024)], 32)
    turn(f, "red", "z", (-0.555, 1.345, 0), [(-0.042, 0.010), (-0.030, 0.010), (-0.029, 0.018), (-0.020, 0.018), (-0.016, 0.013)], 28)
    for x, y, m in ((-0.482, 1.352, "green"), (-0.482, 1.310, "black"), (-0.555, 1.262, "black"), (-0.482, 1.262, "steel_dark")):
        turn(f, "chrome", "z", (x, y, 0), [(-0.044, 0.0135), (-0.040, 0.0135), (-0.039, 0.0115)], 24)
        turn(f, m, "z", (x, y, 0), [(-0.041, 0.0095), (-0.034, 0.0095), (-0.033, 0.008)], 24)
    tube(f, "chrome", [(-0.09, 1.56, 0.05), (-0.17, 1.58, 0.10), (-0.21, 1.50, 0.14), (-0.185, 1.44, 0.135)], 0.006, 10)
    turn(f, "paint_dark", "y", (-0.183, 0, 0.134), [(1.452, 0.012), (1.440, 0.020), (1.405, 0.034), (1.402, 0.034), (1.404, 0.030)], 28)
    turn(f, "lamp", "y", (-0.183, 0, 0.134), [(1.4045, 0.0295), (1.4035, 0.0295)], 28)


def knee():
    c = "Consola"
    top = TABLE_Y - 0.19
    # la consola: ménsula con la panza cortada hacia delante, sus guías y la tapa del husillo
    prism(c, "paint", "x", [(-0.333, 0.45), (-0.333, top - 0.012), (0.175, top - 0.012), (0.175, 0.60), (0.09, 0.47), (0.06, 0.45)], -0.17, 0.17, 0.014, 3)
    for s in (-1, 1):
        prism(c, "paint", "y", [(0.13 * s, -0.333), (0.205 * s, -0.333), (0.205 * s, -0.27), (0.16 * s, -0.24), (0.13 * s, -0.24)], 0.45, top - 0.012, 0.006)
        lever(c, (0.205 * s, 0.70, -0.30), (0.245 * s, 0.655, -0.285), 0.005, 0.010)
        bolt(c, "z", (0.145 * s, 0.64, 0.173), 0.008, 0.008)
        bolt(c, "z", (0.145 * s, 0.72, 0.173), 0.008, 0.008)
    prism(c, "steel", "z", [(-0.105, top - 0.014), (-0.135, top + 0.016), (0.135, top + 0.016), (0.105, top - 0.014)], -0.33, 0.17, 0.0015)
    turn(c, "steel_dark", "y", (0, 0, 0.05), [(0.42, 0.045), (0.425, 0.052), (0.452, 0.052)], 36)
    # el avance transversal (volante con su nonio) y la manivela que sube la consola
    y = top - 0.035
    turn(c, "cast", "z", (0, y, 0), [(0.17, 0.040), (0.19, 0.040), (0.194, 0.034), (0.20, 0.034)], 36)
    turn(c, "chrome", "z", (0, y, 0), [(0.20, 0.031), (0.222, 0.031), (0.224, 0.028)], 40)
    handwheel(c, "z", (0, y, 0.246), 0.072, 0.008, 1.0, 3)
    turn(c, "cast", "z", (-0.10, 0.60, 0), [(0.165, 0.030), (0.195, 0.030), (0.198, 0.026)], 32)
    turn(c, "chrome", "z", (-0.10, 0.60, 0), [(0.198, 0.024), (0.218, 0.024), (0.22, 0.021)], 32)
    tube(c, "steel_dark", [(-0.10, 0.60, 0.228), (-0.02, 0.515, 0.234)], 0.0095, 12, 0)
    turn(c, "black", "z", (-0.02, 0.515, 0), [(0.234, 0.008), (0.245, 0.010), (0.29, 0.013), (0.32, 0.011), (0.326, 0.006)], 20)
    # el carro, con la bomba del engrase, los topes y las palancas que bloquean la mesa
    a, b = top + 0.012, TABLE_Y - 0.072
    loft(c, "paint", "y", [(a, 0, 0, 0.40, 0.33, 0.02), (a + 0.035, 0, 0, 0.40, 0.33, 0.02), (a + 0.055, 0, 0, 0.46, 0.27, 0.02), (b, 0, 0, 0.46, 0.27, 0.02)], 0.006, 4)
    prism(c, "steel", "x", [(-0.085, b - 0.002), (-0.105, b + 0.012), (0.105, b + 0.012), (0.085, b - 0.002)], -0.228, 0.228)
    for x in (-0.12, 0.12):
        cyl(c, "steel_dark", "z", (x, a + 0.075, 0), 0.13, 0.148, 0.011, 0.001, 20)
        lever(c, (x, a + 0.075, 0.143), (x + 0.035, a + 0.045, 0.165), 0.0045, 0.009)
    box(c, "steel_dark", (-0.020, a + 0.058, 0.133), (0.020, a + 0.095, 0.158), 0.003)
    box(c, "label", (-0.05, a + 0.008, 0.1645), (0.05, a + 0.032, 0.1658))
    box(c, "paint_dark", (-0.262, a - 0.10, -0.06), (-0.205, a + 0.03, 0.05), 0.006)
    cyl(c, "chrome", "y", (-0.234, 0, -0.005), a + 0.03, a + 0.055, 0.005, 0.001, 12)
    ball(c, "black", (-0.234, a + 0.062, -0.005), 0.011)
    tube(c, "copper", [(-0.21, a - 0.02, 0.03), (-0.198, a + 0.01, 0.07), (-0.2005, a + 0.02, 0.10)], 0.0025, 8)
    # el fuelle que tapa las guías entre el carro y la columna
    for k in range(9):
        z = -0.325 + 0.0175 * k
        prism(c, "black", "x", [(z, a + 0.004), (z + 0.00875, a + 0.026), (z + 0.0175, a + 0.004)], -0.15, 0.15)


def table():
    t = "Mesa"
    y, w, L = TABLE_Y, 0.127, 0.703
    # la sección con las tres ranuras en T (16 mm de cuello, 27 de cabeza) y los canales de la taladrina, estirada en x
    sec = [(-w, y - 0.048), (-w, y - 0.0008), (-w + 0.012, y - 0.0008), (-w + 0.013, y - 0.007), (-w + 0.024, y - 0.007), (-w + 0.025, y)]
    for k in (-1, 0, 1):
        z = 0.063 * k
        sec += [(z - 0.008, y), (z - 0.008, y - 0.014), (z - 0.0135, y - 0.014), (z - 0.0135, y - 0.026), (z + 0.0135, y - 0.026), (z + 0.0135, y - 0.014),
                (z + 0.008, y - 0.014), (z + 0.008, y)]
    sec += [(w - 0.025, y), (w - 0.024, y - 0.007), (w - 0.013, y - 0.007), (w - 0.012, y - 0.0008), (w, y - 0.0008), (w, y - 0.048),
            (w - 0.022, y - 0.060), (0.108, y - 0.060), (0.088, y - 0.070), (-0.088, y - 0.070), (-0.108, y - 0.060), (-w + 0.022, y - 0.060)]
    prism(t, "table", "x", sec, -L, L)
    for k in (-1, 0, 1):  # el fondo de las ranuras, en sombra
        box(t, "slot", (-L + 0.001, y - 0.0258, 0.063 * k - 0.0132), (L - 0.001, y - 0.0145, 0.063 * k + 0.0132))
    # el carril de los topes delante, con dos topes
    prism(t, "steel_dark", "x", [(w, y - 0.040), (w, y - 0.018), (w + 0.006, y - 0.022), (w + 0.006, y - 0.036)], -0.60, 0.60)
    for x in (-0.42, 0.42):
        box(t, "steel", (x - 0.02, y - 0.043, w + 0.002), (x + 0.02, y - 0.013, w + 0.016), 0.002)
        bolt(t, "z", (x, y - 0.029, w + 0.015), 0.006, 0.006)
    # los soportes de los extremos y sus nonios
    ya = y - 0.036
    for s in (-1, 1):
        loft(t, "cast", "x", [(s * (L - 0.002), 0, ya, 0.20, 0.062, 0.02), (s * (L + 0.018), 0, ya, 0.20, 0.062, 0.02), (s * (L + 0.034), 0, ya, 0.09, 0.062, 0.03)], 0.004, 5)
        for z in (-0.08, 0.08):
            bolt(t, "x", (s * (L + 0.014), ya, z), 0.008, 0.009, s)
    x0 = -(L + 0.034)
    turn(t, "chrome", "x", (0, ya, 0), [(x0, 0.029), (x0 - 0.022, 0.029), (x0 - 0.024, 0.026)], 40)
    # el avance automático, a la derecha: la caja del motor, la palanca y el mando de la velocidad
    x1 = L + 0.034
    loft(t, "paint_dark", "x", [(x1 - 0.002, 0.0, ya - 0.012, 0.115, 0.125, 0.03), (x1 + 0.075, 0.0, ya - 0.012, 0.115, 0.125, 0.03)], 0.008, 6)
    turn(t, "paint_dark", "y", (x1 + 0.038, 0, -0.005), [(ya - 0.16, 0.030), (ya - 0.155, 0.036), (ya - 0.07, 0.036)], 32)
    lever(t, (x1 + 0.038, ya, 0.056), (x1 + 0.038, ya + 0.012, 0.125), 0.005, 0.012, "red")
    cyl(t, "black", "z", (x1 + 0.060, ya - 0.045, 0), 0.055, 0.074, 0.011, 0.002, 20)
    box(t, "label", (x1 + 0.012, ya + 0.028, 0.0565), (x1 + 0.066, ya + 0.044, 0.0582))
    turn(t, "chrome", "x", (0, ya, 0), [(x1 + 0.072, 0.029), (x1 + 0.092, 0.029), (x1 + 0.094, 0.026)], 40)
    handwheel("VolanteI", "x", (x0 - 0.044, ya, 0), 0.068, 0.008, -1.0, 3)
    handwheel("VolanteD", "x", (x1 + 0.114, ya, 0), 0.068, 0.008, 1.0, 3)
    return {"VolanteI": (x0 - 0.044, ya, 0), "VolanteD": (x1 + 0.114, ya, 0)}


reset()
fixed()
knee()
pivots = table()
print("fresadora:", export(os.path.normpath(OUT), pivots))
