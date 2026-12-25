"""Voces de las rapaces del modo asedio (app/siege/snd). El águila es una grabación real (águila calva, Servicio de Parques
Nacionales de EE. UU., dominio público); el halcón, esa misma llamada más aguda y picada; la lechuza, el búho y el buitre son
sintéticos (dibujados a mano por su timbre: chillido ronco, ulular grave y bufido).
Uso: python voces.py <aguila.ogg> <app/siege/snd>. Necesita ffmpeg y numpy."""
import subprocess
import sys

import numpy as np

SR = 44100
rng = np.random.default_rng(7)
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
eagle = np.frombuffer(raw, np.float32).astype(np.float64)


def band(x, lo, hi):
    f = np.fft.rfft(x)
    q = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    return np.fft.irfft(f / np.sqrt(1 + (lo / q) ** 4) / np.sqrt(1 + (q / hi) ** 4), len(x))


def env(n, a, r):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1) * np.minimum((n / SR - t) / r, 1)


def pitch(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def save(name, x, peak=0.8):
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1",
                    f"{sys.argv[2]}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


eagle = band(eagle, 700, 9000)
win = int(0.02 * SR)
e = np.sqrt(np.convolve(eagle ** 2, np.ones(win) / win, "same"))
on = e > e.max() * 0.18
edges = np.flatnonzero(np.diff(np.r_[0, on.astype(int), 0]))
calls = [(a, b) for a, b in zip(edges[::2], edges[1::2]) if b - a > 0.05 * SR]
print("llamadas:", [(round(a / SR, 2), round((b - a) / SR, 2)) for a, b in calls][:30])
a0 = calls[0][0]
for i, at in enumerate([a0, calls[len(calls) // 2][0]]):
    x = eagle[max(at - 800, 0):at + int(1.3 * SR)]
    save(f"aguila_{i + 1}", x * env(len(x), 0.01, 0.25))
loud = max(calls, key=lambda c: e[c[0]:c[1]].max())
one = eagle[max(loud[0] - 200, 0):min(loud[1], loud[0] + int(0.22 * SR))]
one = pitch(one * env(len(one), 0.006, 0.05), 1.3)
for i, (n, gap) in enumerate([(5, 0.15), (3, 0.19)]):
    y = np.zeros(int((n * gap + 0.4) * SR))
    for j in range(n):
        p = int(j * gap * SR)
        y[p:p + len(one)] += one[:len(y) - p] * (0.75 + 0.25 * rng.random())
    save(f"halcon_{i + 1}", y)
for i, dur in enumerate([1.05, 0.8]):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = 1500 + 350 * np.sin(np.pi * t / dur) + 90 * np.cumsum(rng.standard_normal(n)) / np.sqrt(SR)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    y = sum(np.sin(ph * h + 2.5 * np.sin(2 * np.pi * 73 * t)) / h for h in (1, 2, 3)) * 0.35
    y += band(rng.standard_normal(n), 1800, 7000) * 1.6 * (0.7 + 0.3 * np.sin(2 * np.pi * 61 * t))
    save(f"lechuza_{i + 1}", y * env(n, 0.05, 0.35))
for i, notes in enumerate([[(0, .16), (.24, .14), (.45, .5)], [(0, .55)]]):
    y = np.zeros(int(1.2 * SR))
    for at, dur in notes:
        n = int(dur * SR)
        t = np.arange(n) / SR
        ph = 2 * np.pi * np.cumsum(330 - 30 * t / dur + 14 * np.sin(np.pi * t / dur)) / SR
        s = (np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)) * env(n, 0.05, 0.12)
        s += band(rng.standard_normal(n), 250, 700) * 0.12 * env(n, 0.05, 0.1)
        y[int(at * SR):int(at * SR) + n] += s
    save(f"buho_{i + 1}", y)
for i, dur in enumerate([0.95, 0.6]):
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = band(rng.standard_normal(n), 900, 4200) * (0.75 + 0.25 * np.sin(2 * np.pi * (34 + 12 * t) * t))
    y += band(rng.standard_normal(n), 120, 420) * 0.8 * (np.sin(2 * np.pi * 52 * t) > 0.2)
    save(f"buitre_{i + 1}", y * env(n, 0.06, 0.3))
# pasos y cuchillada (sintéticos)
for i in range(3):
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    y = band(rng.standard_normal(n), 90, 480 + 60 * i) * np.exp(-t * 48) + band(rng.standard_normal(n), 1500, 5200) * np.exp(-t * 85) * 0.35
    y[int(0.045 * SR):] += (band(rng.standard_normal(n), 300, 1800) * np.exp(-t * 60) * 0.3)[:n - int(0.045 * SR)]
    save(f"paso_{i + 1}", y * env(n, 0.002, 0.03))
n = int(0.28 * SR)
t = np.arange(n) / SR
y = band(rng.standard_normal(n), 700, 3600) * np.sin(np.pi * t / 0.28) ** 3
save("cuchillo", y, 0.6)
