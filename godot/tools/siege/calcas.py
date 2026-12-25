"""Calcas y carteles del modo asedio, dibujados aquí: zarpazos en la pared, grietas, manchas, huellas, papeles, señales y seis
carteles de taller. Uso: python calcas.py <app/siege/tex> <fuente.ttf|otf>. Necesita pillow y numpy."""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

out, face = sys.argv[1], sys.argv[2]
random.seed(11)
S = 256
A = Image.new("RGBA", (S * 4, S * 4), (0, 0, 0, 0))


def font(px):
    return ImageFont.truetype(face, px)


def cell(i, im):
    A.paste(im.resize((S, S), Image.LANCZOS), ((i % 4) * S, (i // 4) * S))


def blank(k=4):
    return Image.new("RGBA", (S * k, S * k), (0, 0, 0, 0))


def slash(d, x0, y0, x1, y1, w, bend):
    """Un surco: ancho en medio, afilado en las puntas, con el fondo oscuro y un borde claro de yeso saltado."""
    n = 60
    for lay, (grow, col) in enumerate([(1.9, (196, 188, 174, 150)), (1.0, (22, 18, 16, 255))]):
        for i in range(n + 1):
            u = i / n
            b = math.sin(math.pi * u) * bend
            x = x0 + (x1 - x0) * u + b * (y1 - y0) / 900 + random.uniform(-2, 2) * (2 - lay)
            y = y0 + (y1 - y0) * u - b * (x1 - x0) / 900
            r = w * math.sin(math.pi * min(u ** 0.6, 1)) * grow * random.uniform(0.8, 1.15) + 0.5
            d.ellipse([x - r, y - r, x + r, y + r], fill=col)


for i, (n, gap, w) in enumerate([(3, 170, 15), (4, 140, 17), (4, 150, 24)]):
    im = blank()
    d = ImageDraw.Draw(im)
    for j in range(n):
        x = 512 + (j - (n - 1) / 2) * gap
        short = 90 * abs(j - (n - 1) / 2)
        slash(d, x + 120, 90 + short, x - 150, 940 - short * random.uniform(0.6, 1.4), w * random.uniform(0.8, 1.1), 90)
    cell(i, im)
im = blank()  # punciones: cuatro talones
d = ImageDraw.Draw(im)
for x, y in [(330, 330), (520, 270), (700, 340), (540, 760)]:
    for r, c in [(78, (190, 182, 168, 130)), (46, (24, 20, 18, 255))]:
        pts = [(x + math.cos(a) * r * random.uniform(0.7, 1.25), y + math.sin(a) * r * random.uniform(0.7, 1.25)) for a in np.linspace(0, 6.28, 16)[:-1]]
        d.polygon(pts, fill=c)
    slash(d, x, y, x + random.randint(-140, 140), y + 150, 5, 20)
cell(3, im)


def blot(col, soft, k=14, spread=260):
    im = blank()
    d = ImageDraw.Draw(im)
    for _ in range(k):
        a, r = random.uniform(0, 6.28), random.uniform(0, spread)
        x, y, q = 512 + math.cos(a) * r, 512 + math.sin(a) * r, random.uniform(60, 210)
        d.ellipse([x - q, y - q * random.uniform(0.6, 1), x + q, y + q], fill=col)
    return im.filter(ImageFilter.GaussianBlur(soft))


cell(4, blot((12, 10, 9, 205), 16))  # aceite
cell(5, blot((6, 5, 5, 150), 60))  # hollín
im = blank()  # grieta
d = ImageDraw.Draw(im)


def crack(x, y, a, length, w):
    while length > 0 and w > 1:
        nx, ny = x + math.cos(a) * 34, y + math.sin(a) * 34
        d.line([x, y, nx, ny], fill=(18, 16, 15, 235), width=int(w))
        if random.random() < 0.22:
            crack(nx, ny, a + random.choice([-1, 1]) * random.uniform(0.5, 1.1), length * 0.5, w * 0.6)
        x, y, a, length, w = nx, ny, a + random.uniform(-0.45, 0.45), length - 34, w * 0.965


crack(120, 60, 0.9, 1150, 13)
cell(6, im)
im = blank()  # huellas de garra con barro
d = ImageDraw.Draw(im)
for x, y in [(300, 260), (640, 700)]:
    d.ellipse([x - 40, y - 30, x + 40, y + 70], fill=(40, 30, 22, 200))
    for a in (-2.2, -1.57, -0.94):
        for k in range(1, 7):
            r = 20 - k
            d.ellipse([x + math.cos(a) * k * 30 - r, y + math.sin(a) * k * 30 - r, x + math.cos(a) * k * 30 + r, y + math.sin(a) * k * 30 + r], fill=(40, 30, 22, 205))
        slash(d, x + math.cos(a) * 185, y + math.sin(a) * 185, x + math.cos(a) * 235, y + math.sin(a) * 235, 9, 0)
cell(7, im.filter(ImageFilter.GaussianBlur(2)))
for i, kind in enumerate(["texto", "plano"]):  # papeles
    im = blank()
    d = ImageDraw.Draw(im)
    d.polygon([(190, 110), (840, 130), (825, 930), (170, 905)], fill=(206, 198, 176, 255))
    if kind == "texto":
        for y in range(190, 860, 44):
            d.line([(240, y), (240 + random.randint(300, 530), y + 8)], fill=(70, 66, 60, 255), width=9)
    else:
        d.rectangle([260, 220, 740, 560], outline=(60, 84, 120, 255), width=8)
        d.ellipse([400, 300, 600, 500], outline=(60, 84, 120, 255), width=8)
        d.line([(230, 390), (780, 390)], fill=(150, 60, 50, 255), width=5)
        for y in range(620, 850, 46):
            d.line([(250, y), (640, y + 4)], fill=(80, 90, 110, 255), width=8)
    d.polygon([(840, 130), (740, 126), (838, 236)], fill=(160, 152, 132, 255))
    cell(8 + i, im)
im = blank()  # pluma
d = ImageDraw.Draw(im)
for k in range(120):
    u = k / 119
    x, y = 220 + 580 * u, 800 - 560 * u
    w = 120 * math.sin(math.pi * min(0.12 + u * 0.95, 1)) ** 0.7
    c = (96, 72, 50, 255) if (k // 12) % 2 else (150, 122, 90, 255)
    d.line([(x, y), (x - w * 0.9, y - w * 0.35)], fill=c, width=8)
    d.line([(x, y), (x + w * 0.35, y + w * 0.9)], fill=c, width=8)
d.line([(150, 868), (800, 240)], fill=(214, 204, 186, 255), width=9)
cell(10, im)
im = blank()  # paja
d = ImageDraw.Draw(im)
for _ in range(260):
    x, y, a, r = random.gauss(512, 170), random.gauss(512, 170), random.uniform(0, 6.28), random.randint(70, 210)
    c = random.randint(120, 200)
    d.line([(x, y), (x + math.cos(a) * r, y + math.sin(a) * r)], fill=(c, int(c * 0.8), int(c * 0.42), 255), width=9)
cell(11, im)
im = blank()  # peligro eléctrico
d = ImageDraw.Draw(im)
d.polygon([(512, 90), (950, 880), (74, 880)], fill=(20, 20, 20, 255))
d.polygon([(512, 180), (872, 832), (152, 832)], fill=(236, 186, 32, 255))
d.polygon([(560, 330), (420, 590), (506, 590), (450, 790), (630, 510), (536, 510)], fill=(20, 20, 20, 255))
cell(12, im)
im = blank()  # salida
d = ImageDraw.Draw(im)
d.rounded_rectangle([40, 300, 984, 720], 40, fill=(30, 104, 66, 255))
d.text((512, 510), "SALIDA", font=font(230), anchor="mm", fill=(230, 240, 232, 255))
cell(13, im)
im = blank()  # franjas
d = ImageDraw.Draw(im)
d.rectangle([0, 380, 1024, 644], fill=(224, 172, 28, 255))
for x in range(-300, 1100, 190):
    d.polygon([(x, 644), (x + 95, 644), (x + 359, 380), (x + 264, 380)], fill=(24, 24, 24, 255))
cell(14, im)
im = blank()  # diana de tiro
d = ImageDraw.Draw(im)
d.rectangle([150, 60, 874, 964], fill=(204, 196, 178, 255))
for r, c in [(330, (30, 30, 30, 255)), (260, (204, 196, 178, 255)), (190, (30, 30, 30, 255)), (110, (204, 196, 178, 255)), (50, (170, 40, 32, 255))]:
    d.ellipse([512 - r, 512 - r, 512 + r, 512 + r], fill=c)
for _ in range(14):
    x, y = random.gauss(500, 130), random.gauss(520, 130)
    d.ellipse([x - 12, y - 12, x + 12, y + 12], fill=(8, 8, 8, 255))
cell(15, im)
# el color sigue por debajo de lo transparente, para que los bordes no salgan negros al encoger
A.save(f"{out}/calcas.png", optimize=True)

W, H = 512, 768
P = Image.new("RGB", (W * 3, H * 2))
INK, PAPER, REDC = (32, 34, 38), (214, 203, 176), (158, 46, 36)


def poster(i, bg, draw):
    im = Image.new("RGB", (W, H), bg)
    draw(ImageDraw.Draw(im))
    n = np.asarray(im).astype(np.float32)
    g = np.random.default_rng(i).normal(0, 1, (H // 8, W // 8))
    g = np.asarray(Image.fromarray(g.astype(np.float32)).resize((W, H), Image.BICUBIC))
    n = n * (0.88 + 0.07 * g[..., None]) * np.array([1.0, 0.97, 0.9])
    P.paste(Image.fromarray(np.clip(n, 0, 255).astype(np.uint8)), ((i % 3) * W, (i // 3) * H))


def center(d, y, t, px, col):
    d.text((W / 2, y), t, font=font(px), anchor="mm", fill=col)


def gafas(d):
    for x in (165, 347):
        d.ellipse([x - 86, 250, x + 86, 422], fill=(190, 214, 220), outline=INK, width=20)
        d.line([(x - 30, 380), (x + 34, 296)], fill=(240, 248, 250), width=12)
    d.line([(236, 330), (276, 330)], fill=INK, width=20)
    center(d, 110, "LAS GAFAS", 72, REDC)
    center(d, 545, "TIENES DOS OJOS.", 42, INK)
    center(d, 605, "NO HAY RECAMBIO.", 42, INK)


def mohs(d):
    center(d, 58, "ESCALA DE MOHS", 50, PAPER)
    for k, t in enumerate(["Talco", "Yeso", "Calcita", "Fluorita", "Apatito", "Ortosa", "Cuarzo", "Topacio", "Corindón", "Diamante"]):
        y = 128 + k * 54
        d.rectangle([44, y - 21, 44 + 25 * (k + 1), y + 21], fill=(60 + 16 * k, 92 + 13 * k, 112 + 13 * k))
        d.text((60, y), f"{k + 1}", font=font(32), anchor="lm", fill=(16, 18, 22))
        d.text((W - 40, y), t, font=font(29), anchor="rm", fill=PAPER)
    center(d, 712, "El de abajo raya al de arriba", 28, PAPER)


def halcon(d):
    center(d, 80, "SE BUSCA", 78, REDC)
    d.rectangle([70, 150, W - 70, 500], fill=(180, 168, 140), outline=INK, width=6)
    d.polygon([(256, 215), (292, 250), (290, 290), (440, 262), (330, 350), (296, 372), (282, 440), (256, 474), (230, 440), (216, 372), (182, 350), (72, 262), (222, 290), (220, 250)], fill=INK)
    center(d, 560, "HALCÓN PEREGRINO", 42, INK)
    center(d, 622, "Última vez: ventana de la radio", 28, INK)
    center(d, 676, "No acercarse. Lleva titanio.", 30, REDC)


def orden(d):
    center(d, 110, "ORDEN", 100, PAPER)
    center(d, 205, "Y LIMPIEZA", 70, PAPER)
    d.rectangle([246, 270, 266, 520], fill=(196, 150, 92))
    d.polygon([(196, 520), (316, 520), (356, 640), (156, 640)], fill=(222, 186, 96))
    for x in range(172, 350, 22):
        d.line([(x, 640), (x * 0.7 + 78, 540)], fill=(150, 116, 50), width=5)
    center(d, 704, "La viruta corta. Bárrela.", 34, PAPER)


def corte(d):
    center(d, 70, "VELOCIDAD DE CORTE", 41, INK)
    center(d, 180, "vc = π · D · n / 1000", 44, REDC)
    d.ellipse([156, 260, 356, 460], outline=INK, width=12)
    d.line([(156, 360), (356, 360)], fill=INK, width=5)
    center(d, 336, "D", 36, INK)
    d.arc([126, 230, 386, 490], 200, 320, fill=REDC, width=10)
    for k, t in enumerate(["vc  m/min", "D   mm", "n   rev/min"]):
        d.text((130, 540 + k * 56), t, font=font(36), anchor="lm", fill=INK)


def manos(d):
    center(d, 96, "AFILA", 104, INK)
    center(d, 196, "LA HERRAMIENTA", 50, INK)
    d.ellipse([136, 270, 376, 510], fill=(110, 112, 116), outline=INK, width=10)
    d.ellipse([236, 370, 276, 410], fill=INK)
    for a in np.linspace(-0.5, 0.35, 14):
        d.line([(376, 390), (376 + 110 * math.cos(a), 390 + 150 * math.sin(a))], fill=(228, 140, 30), width=5)
    center(d, 590, "NO LOS DEDOS", 60, REDC)
    center(d, 690, "Ranura del apoyo: 2 mm", 32, INK)


for i, (bg, f) in enumerate([(PAPER, gafas), ((34, 40, 48), mohs), (PAPER, halcon), ((38, 66, 62), orden), ((206, 206, 190), corte), ((216, 190, 120), manos)]):
    poster(i, bg, f)
P.resize((1152, 1152), Image.LANCZOS).save(f"{out}/carteles.jpg", quality=86)
