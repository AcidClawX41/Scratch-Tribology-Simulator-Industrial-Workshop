"""Sonidos del edificio del modo asedio (app/siege/snd), todos sintéticos: lluvia, truenos, interruptor, discos girando,
descarga eléctrica, vapor, casquillo, lanzadiscos, papel, rotor del climatizador y gota.
Uso: python edificio.py <app/siege/snd>. Necesita ffmpeg y numpy."""
import subprocess
import sys

import numpy as np

SR = 44100
rng = np.random.default_rng(23)


def band(x, lo, hi):
    f = np.fft.rfft(x)
    q = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    return np.fft.irfft(f / np.sqrt(1 + (lo / q) ** 4) / np.sqrt(1 + (q / hi) ** 4), len(x))


def noise(n):
    return rng.standard_normal(n)


def env(n, a, r):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1) * np.minimum((n / SR - t) / r, 1)


def loop(x, s=0.4):
    """Bucle sin costura: la cola se funde con el principio."""
    k = int(s * SR)
    w = np.sqrt(np.linspace(0, 1, k))
    y = x[:-k].copy()
    y[:k] = y[:k] * w + x[-k:] * w[::-1]
    return y


def save(name, x, peak=0.8):
    x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1",
                    f"{sys.argv[1]}/{name}.ogg"], input=x.astype(np.float32).tobytes(), check=True)


# lluvia: siseo y miles de gotas
n = int(6.4 * SR)
y = band(noise(n), 1800, 7500) * 0.32 + band(noise(n), 250, 900) * 0.14
for _ in range(1500):
    p, k = rng.integers(0, n - 900), rng.integers(200, 800)
    t = np.arange(k) / SR
    y[p:p + k] += np.sin(2 * np.pi * rng.uniform(1200, 5200) * t) * np.exp(-t * rng.uniform(300, 900)) * rng.uniform(0.2, 1.4) ** 2
save("lluvia", loop(y), 0.7)
# truenos: chasquido lejano y retumbar que rueda
for i, (dur, crack) in enumerate([(5.2, 0.5), (6.4, 0.12)]):
    n = int(dur * SR)
    t = np.arange(n) / SR
    roll = sum(np.exp(-((t - c) / w) ** 2) * a for c, w, a in [(0.25, 0.22, 1.0), (0.9, 0.5, 0.7), (1.9, 0.6, 0.55), (3.0, 0.8, 0.35)])
    y = band(noise(n), 28, 130) * roll * 2.4 + band(noise(n), 90, 420) * roll * np.exp(-t * 0.9)
    y += band(noise(n), 500, 3200) * np.exp(-t * 7) * crack
    save(f"trueno_{i + 1}", y * env(n, 0.02, 1.4), 0.9)
# interruptor de cuchilla y zumbido que arranca
n = int(1.7 * SR)
t = np.arange(n) / SR
y = band(noise(n), 300, 5000) * np.exp(-t * 60) * 1.6
p = int(0.09 * SR)
y[p:] += (band(noise(n), 200, 3200) * np.exp(-t * 34) * 2.2)[:n - p]
hum = sum(np.sin(2 * np.pi * 50 * h * t) / h for h in (2, 4, 6, 10)) * np.clip((t - 0.15) * 2.2, 0, 1)
save("interruptor", (y + hum * 0.5) * env(n, 0.001, 0.5))
# discos de la radial: motores con silbido
n = int(3.4 * SR)
t = np.arange(n) / SR
y = np.zeros(n)
for f in (183.0, 187.5, 192.0):
    ph = 2 * np.pi * f * t + 0.5 * np.sin(2 * np.pi * 5.3 * t)
    y += sum(np.sin(ph * h) / h ** 0.9 for h in (1, 2, 3, 5, 8)) * 0.3
y += band(noise(n), 2600, 8500) * 0.75 * (0.85 + 0.15 * np.sin(2 * np.pi * 31 * t))
save("discos", loop(y), 0.7)
# descarga: zumbido a 100 Hz troceado y chispazos
n = int(3.0 * SR)
t = np.arange(n) / SR
gate = np.repeat((rng.random(n // 900 + 1) > 0.35).astype(float), 900)[:n]
gate = np.convolve(gate, np.ones(160) / 160, "same")
y = np.sign(np.sin(2 * np.pi * 100 * t)) * 0.35 + band(noise(n), 1500, 9000) * np.abs(np.sin(2 * np.pi * 100 * t)) ** 6 * 1.5
y = y * (0.25 + gate)
for _ in range(26):
    p = rng.integers(0, n - 3000)
    y[p:p + 3000] += noise(3000) * np.exp(-np.arange(3000) / 260) * rng.uniform(0.6, 1.8)
save("descarga", loop(band(y, 90, 9000)), 0.75)
# vapor a presión
n = int(3.2 * SR)
y = band(noise(n), 1400, 9000) + band(noise(n), 180, 700) * 0.5
save("vapor", loop(y * (0.88 + 0.12 * np.sin(2 * np.pi * 2.3 * np.arange(n) / SR))), 0.6)
# casquillos
for i in range(2):
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for at, a in [(0.0, 1.0), (0.11 + 0.03 * i, 0.55), (0.19 + 0.04 * i, 0.3)]:
        p = int(at * SR)
        s = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * k) for f, k in [(4100 + 300 * i, 42), (6350, 60), (8900 - 400 * i, 80)])
        y[p:] += s[:n - p] * a
    save(f"casquillo_{i + 1}", y * env(n, 0.0005, 0.1), 0.6)
# lanzadiscos: muelle, disco que sale y silbido que se va
for i in range(2):
    n = int(0.75 * SR)
    t = np.arange(n) / SR
    y = band(noise(n), 160, 2400) * np.exp(-t * 38) * 2.0
    f = 2600 * np.exp(-t * 1.5) + 420 + 60 * i
    y += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6.5) * 0.7 * (0.7 + 0.3 * np.sin(2 * np.pi * 87 * t))
    y += band(noise(n), 3000, 9000) * np.exp(-t * 9) * 0.6
    save(f"lanzadiscos_{i + 1}", y * env(n, 0.001, 0.2), 0.85)
# papel
n = int(0.55 * SR)
t = np.arange(n) / SR
g = np.interp(t, np.linspace(0, 0.55, 24), rng.random(24) ** 2)
save("papel", band(noise(n), 1300, 7800) * g * env(n, 0.02, 0.15), 0.6)
# rotor del climatizador
n = int(4.4 * SR)
t = np.arange(n) / SR
y = band(noise(n), 70, 420) * (0.75 + 0.25 * np.sin(2 * np.pi * 11 * t)) + 0.12 * np.sin(2 * np.pi * 98 * t) + band(noise(n), 700, 2400) * 0.12
save("rotor", loop(y), 0.6)
# gotas
for i in range(3):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 620 + 170 * i + 900 * np.clip(t * 14, 0, 1)
    save(f"gota_{i + 1}", np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 26) * env(n, 0.003, 0.05), 0.5)
