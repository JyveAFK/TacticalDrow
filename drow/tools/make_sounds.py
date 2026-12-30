"""Makes the placeholder sounds in drow/sound/ from nothing. Needs Python 3 with numpy. From the project folder: python3 drow/tools/make_sounds.py"""
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sound")
rng = np.random.default_rng(7)


def noise(seconds, low, high):
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1.0 / RATE)
    spectrum = np.exp(2j * np.pi * rng.random(f.size)) * ((f > low) & (f < high))
    out = np.fft.irfft(spectrum, n)
    return out / np.max(np.abs(out))


def fade(n, seconds):
    return np.exp(-np.arange(n) / RATE / seconds)


def save(name, sound, loud):
    sound = np.tanh(sound)
    sound = sound / np.max(np.abs(sound)) * loud
    sound[-200:] *= np.linspace(1.0, 0.0, 200)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((sound * 32767).astype("<i2").tobytes())


def rifle():
    n = int(0.55 * RATE)
    t = np.arange(n) / RATE
    crack = noise(0.55, 900, 9000) * fade(n, 0.018) * 1.6
    body = noise(0.55, 120, 1400) * fade(n, 0.06) * 1.3
    thump = np.sin(2 * np.pi * (55 * t + 2.2 * (1 - np.exp(-t * 38)))) * fade(n, 0.07) * 1.4
    tail = noise(0.55, 200, 2500) * fade(n, 0.16) * 0.22
    save("rifle", crack + body + thump + tail, 0.8)


def impact():
    n = int(0.25 * RATE)
    t = np.arange(n) / RATE
    ring = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((2310, 0.35), (3470, 0.25), (5120, 0.15))) * fade(n, 0.035)
    save("impact", noise(0.25, 500, 7000) * fade(n, 0.014) + ring, 0.6)


def click(at, n, tone):
    out = np.zeros(n)
    m = int(0.09 * RATE)
    t = np.arange(m) / RATE
    start = int(at * RATE)
    out[start:start + m] = noise(0.09, 700, 8000)[:m] * fade(m, 0.008) + np.sin(2 * np.pi * tone * t) * fade(m, 0.015) * 0.5
    return out


def reload():
    """Magazine out, in, and the bolt: over about the time RifleSettings.fltReloadSeconds takes."""
    n = int(1.8 * RATE)
    save("reload", click(0.18, n, 620) + click(1.0, n, 480) * 1.3 + click(1.45, n, 900) + click(1.56, n, 700) * 1.2, 0.5)


os.makedirs(OUT, exist_ok=True)
rifle()
impact()
reload()
