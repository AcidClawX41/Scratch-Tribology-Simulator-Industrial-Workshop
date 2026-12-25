"""Prepara los sonidos del modo asedio (app/siege/snd/*.ogg) desde las grabaciones libres de THIRD-PARTY-NOTICES.md.

Uso: python sonidos.py <carpeta con las grabaciones> <app/siege/snd>. Necesita ffmpeg y numpy. Corta cada toma por su
golpe, la pasa a mono de 44,1 kHz, iguala el pico y mezcla capas (un zarpazo en madera = arrastre + astillas).
"""
import pathlib
import subprocess
import sys

import numpy as np

SR = 44100
ROOT, OUT = sys.argv[1], sys.argv[2]
G = "ff/Prepared SFX Library/"
W = "xs/100-CC0-wood-metal-SFX/"
C = "xs/80-CC0-creature-SFX_0/"
B = "xs/sfx_breaking_and_falling/"
S = "xs/scrapes/"
A = "xs/beast_or_animal/Beast or Animal/"


def find(f):
    """La ruta de una toma; si el paquete la trae en una subcarpeta, la busca por su nombre."""
    p = pathlib.Path(ROOT, f)
    return p if p.exists() else next(q for q in p.parent.rglob(p.name) if q.is_file())


def load(f, at=0.0, dur=None, pitch=1.0):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(at), "-i", str(find(f))] + (["-t", str(dur)] if dur else [])
    raw = subprocess.run(cmd + ["-ac", "1", "-ar", str(int(SR / pitch)), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    assert len(x), f
    return x


def fade(x, out=0.15, into=0.002):
    n, m = int(SR * out), int(SR * into)
    x = x.copy()
    n, m = min(n, len(x)), max(min(m, len(x)), 1)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    x[:m] *= np.linspace(0, 1, m)
    return x


def band(x, lo, hi):
    f = np.fft.rfft(x)
    q = np.fft.rfftfreq(len(x), 1 / SR)
    f *= 1 / np.sqrt(1 + (lo / np.maximum(q, 1)) ** 4) / np.sqrt(1 + (q / hi) ** 4)
    return np.fft.irfft(f, len(x))


def mix(*layers):
    """Capas (muestra, ganancia, retraso en s), cada una con el pico a 1 antes de sumar."""
    n = max(len(x) + int(d * SR) for x, _g, d in layers)
    y = np.zeros(n)
    for x, g, d in layers:
        i = int(d * SR)
        y[i:i + len(x)] += x / max(np.abs(x).max(), 1e-6) * g
    return y


def loop(x, cross=0.6):
    n = int(cross * SR)
    k = np.sqrt(np.linspace(0, 1, n))
    y = x[:-n].copy()
    y[:n] = y[:n] * k + x[-n:] * k[::-1]
    return y


def save(name, x, peak=0.9, q=4):
    x = np.tanh(x / max(np.abs(x).max(), 1e-6) * 1.25)
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-map_metadata", "-1",
                    "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


def shot(name, f, ats, dur=1.5, **k):
    for i, at in enumerate(ats):
        save(f"{name}_{i + 1}", fade(load(G + f, at - 0.012, dur, **k), dur * 0.7), q=5)


def guns():
    shot("colt", "1911/A_42P.wav", [0.94, 5.0])
    shot("revolver", "Smith & Wesson 642/V_22P.wav", [0.67, 5.5])
    shot("cerrojo", "Mosin Nagant/M_26P.wav", [1.13, 6.1], 2.0)
    shot("asalto", "AK-47/C_28P.wav", [0.61, 3.25, 6.02], 1.2)
    shot("bombeo", "Model 12/K_22P.wav", [0.84, 7.44], 1.8)
    shot("recortada", "Mossberg/N_30P.wav", [1.69, 4.96], 2.0, pitch=0.9)
    # del Carl Gustav M45, dos disparos sueltos de una ráfaga corta
    shot("subfusil", "Carl Gustav M45/G_20P.wav", [0.34, 2.25, 5.26], 0.9)
    save("seco", fade(load("snd/singlebullet1.wav"), 0.05), 0.5)
    save("cargador_fuera", fade(load("snd/clipload2.wav"), 0.03), 0.6)
    save("cargador_dentro", fade(load("snd/clipload1.wav"), 0.05), 0.75)
    save("corredera", fade(load("snd/shotguncock_0.wav"), 0.1), 0.7)
    save("cartucho", fade(load("xs/shotgunsounds/ShotgunSounds/First Shell.mp3"), 0.05), 0.6)
    save("cerrojo_mano", fade(load("snd/gunreload1.wav", 0.1, 0.9), 0.1), 0.6)


def claws():
    # arañazos: el arrastre es una grabación y encima va lo que hace cada material
    for i, (a, b) in enumerate([(S + "scrape-1.ogg", W + "wood_cracking_04.ogg"), (S + "scrape-2.ogg", W + "wood_cracking_02.ogg"),
                                (S + "scrape-1.ogg", W + "wood_squeak_01.ogg")]):
        x = load(a, 0.1 * i, 0.55, pitch=[1.0, 0.85, 1.2][i])
        save(f"arana_madera_{i + 1}", fade(mix((band(x, 180, 5200), 1.0, 0.0), (load(b), 0.55, 0.12), (load(W + "wood_hammer_01.ogg"), 0.4, 0.0)), 0.2))
    for i, n in enumerate([4, 5, 7]):
        x = load(S + f"scrape-{n}.ogg", 0.05, 0.6, pitch=[1.0, 1.2, 0.9][i])
        save(f"arana_metal_{i + 1}", fade(mix((band(x, 900, 12000), 1.0, 0.0), (load(W + f"metal_sheet_0{i + 1}.ogg"), 0.35, 0.0)), 0.25))
    for i, n in enumerate([3, 6, 8]):
        x = load(S + f"scrape-{n}.ogg", 0.05, 0.5, pitch=[1.5, 1.35, 1.7][i])
        save(f"arana_piedra_{i + 1}", fade(mix((band(x, 2200, 15000), 1.0, 0.0), (load(B + f"bfh1_glass_hit_0{1 + i % 2}.ogg", pitch=1.2), 0.4, 0.02)), 0.2))
    # penetraciones: golpe seco y la garra que entra
    crack = "xs/independent_nu_ljudbank-wood_crack_hit_destruction/"
    ck = [f"{crack}crack0{n}.mp3.flac" for n in (1, 3, 5)]
    for i in range(2):
        save(f"clava_madera_{i + 1}", fade(mix((load(B + f"bfh1_wood_hit_0{i + 1}.ogg"), 1.0, 0.0), (load(ck[i])[: SR // 2], 0.8, 0.03)), 0.2))
        save(f"clava_metal_{i + 1}", fade(mix((load(B + f"bfh1_metal_hit_0{[2, 4][i]}.ogg"), 1.0, 0.0), (load(W + f"metal_sheet_0{[3, 6][i]}.ogg", pitch=0.8), 0.7, 0.02)), 0.2))
        save(f"clava_piedra_{i + 1}", fade(mix((load(B + "bfh1_rock_hit_01.ogg"), 1.0, 0.0), (load(B + f"bfh1_glass_breaking_0{[2, 5][i]}.ogg"), 0.7, 0.01)), 0.2))
        save(f"rompe_madera_{i + 1}", fade(mix((load(W + f"wood_breaking_0{i + 1}.ogg"), 1.0, 0.0), (load(ck[i + 1])[: SR], 0.9, 0.0), (load(W + f"wood_falling_0{i + 1}.ogg"), 0.5, 0.25)), 0.3))
        save(f"rompe_metal_{i + 1}", fade(mix((load(W + f"metal_falling_0{i + 1}.ogg"), 1.0, 0.05), (load(B + f"bfh1_metal_hit_0{[2, 4][i]}.ogg", pitch=0.7), 0.8, 0.0)), 0.3))
        save(f"rompe_piedra_{i + 1}", fade(mix((load(B + f"bfh1_glass_breaking_0{[4, 6][i]}.ogg"), 1.0, 0.0), (load(B + f"bfh1_rock_breaking_0{i + 1}.ogg"), 0.8, 0.0), (load(B + f"bfh1_glass_falling_0{i + 2}.ogg"), 0.5, 0.2)), 0.3))
        # la carne: corto, sordo
        save(f"carne_{i + 1}", fade(mix((band(load(f"xs/independent_nu_ljudbank-break_crunch_impact/impactcrunch0{i + 1}.mp3.flac")[: SR // 3], 80, 2600), 1.0, 0.0), (load(W + f"wood_hammer_0{i + 1}.ogg"), 0.6, 0.0)), 0.12), 0.7)
        save(f"martillo_{i + 1}", fade(mix((load(W + f"wood_hammer_0{i + 1}.ogg"), 1.0, 0.0), (load(W + f"hammer_0{i + 1}.ogg"), 0.4, 0.0)), 0.1), 0.7)
    save("coloca_madera", fade(load(W + "wood_hit_04.ogg"), 0.1), 0.7)
    save("coloca_metal", fade(load(W + "metal_slam_01.ogg"), 0.2), 0.6)
    save("coloca_piedra", fade(mix((load(B + "bfh1_glass_hit_02.ogg", pitch=0.7), 0.8, 0.0), (load(B + "bfh1_rock_hit_01.ogg"), 0.8, 0.02)), 0.2), 0.6)


def world():
    save("fuego", loop(load("snd/fire.wav", 1.0, 10.0)), 0.6, 3)
    save("ambiente", loop(load("snd/ambient_horror_0.ogg", 0.5), 2.0), 0.5, 2)
    save("puerta", fade(mix((load(W + "wood_slam_04.ogg"), 1.0, 0.0), (load(B + "bfh1_falling_01.ogg"), 0.8, 0.1), (load(B + "bfh1_wood_falling_01.ogg"), 0.7, 0.3)), 0.4))
    save("explosion", fade(mix((band(load(G + "Model 12/K_17P.wav", 0.89, 2.2, pitch=0.42), 25, 2600), 1.0, 0.0), (band(load("snd/fire.wav", 5.0, 2.0, pitch=0.6), 60, 3000), 0.35, 0.05),
                                (load(B + "bfh1_rock_falling_01.ogg", pitch=0.8), 0.35, 0.35)), 1.4), 0.95)
    save("compra", fade(load(W + "metal_open_01.ogg"), 0.2), 0.6)


def beasts():
    save("oso_1", fade(load("xs/bear/bear_01.ogg"), 0.2))
    save("oso_2", fade(load("xs/bear/bear_02.ogg"), 0.2))
    save("tigre_1", fade(mix((load(A + "Growl 2.wav", pitch=1.15), 1.0, 0.0), (load(A + "Voice.wav", pitch=0.8), 0.5, 0.2)), 0.4))
    save("tigre_2", fade(mix((load(A + "Growl 1.wav", pitch=1.05), 1.0, 0.0), (load(C + "roar_02.ogg", pitch=0.8), 0.6, 0.3)), 0.4))
    save("velociraptor_1", fade(mix((load(C + "scream_01.ogg", pitch=0.75), 1.0, 0.0), (load(C + "monster_05.ogg", pitch=0.8), 0.6, 0.05)), 0.2))
    save("velociraptor_2", fade(mix((load(C + "scream_02.ogg", pitch=0.65), 1.0, 0.0), (load(C + "monster_02.ogg", pitch=0.7), 0.7, 0.1)), 0.2))
    # el casuario retumba por debajo de los 60 Hz: aquí, algo más arriba para que un altavoz pequeño lo dé
    save("casuario_1", fade(mix((load(C + "monster_04.ogg", pitch=0.7), 1.0, 0.0), (load(C + "monster_07.ogg", pitch=0.6), 0.6, 0.1)), 0.3))
    save("casuario_2", fade(load(C + "monster_07.ogg", pitch=0.75), 0.3))


for part in (guns, claws, world, beasts):
    part()
