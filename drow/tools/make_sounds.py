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


def bang(name, seconds, crack, body, thump, deep, tail, loud):
    """Another gun: how long and how loud the crack, the body, the thump (at this many Hz) and the tail are."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    out = noise(seconds, 900, 9000) * fade(n, crack[0]) * crack[1] + noise(seconds, 120, 1400) * fade(n, body[0]) * body[1]
    out += np.sin(2 * np.pi * (deep * t + 2.2 * (1 - np.exp(-t * 38)))) * fade(n, thump[0]) * thump[1] + noise(seconds, 200, 2500) * fade(n, tail[0]) * tail[1]
    save(name, out, loud)


def guns():
    bang("smg", 0.35, (0.013, 1.5), (0.035, 1.1), (0.04, 0.8), 75, (0.09, 0.18), 0.7)
    bang("shotgun", 0.9, (0.03, 1.5), (0.1, 1.7), (0.13, 1.9), 42, (0.24, 0.35), 0.9)
    bang("machine_gun", 0.5, (0.02, 1.4), (0.07, 1.5), (0.08, 1.8), 48, (0.13, 0.22), 0.85)
    # Silenced: a puff and the slide, hardly a crack.
    n = int(0.3 * RATE)
    save("pistol", noise(0.3, 250, 2600) * fade(n, 0.022) * 1.2 + click(0.035, n, 1500) * 0.25 + click(0.075, n, 1100) * 0.18, 0.32)


def loading():
    """As reload(), for a pistol, a machine gun, and one shell of the shotgun."""
    n = int(1.3 * RATE)
    save("reload_short", click(0.13, n, 760) + click(0.7, n, 620) * 1.2 + click(1.05, n, 1100), 0.45)
    n = int(4.2 * RATE)
    save("reload_long", click(0.44, n, 420) * 1.2 + click(2.31, n, 340) * 1.5 + click(2.5, n, 500) + click(3.35, n, 620) + click(3.61, n, 480) * 1.4, 0.5)
    n = int(0.52 * RATE)
    save("shell", click(0.0, n, 300) * 0.0 + click(0.4, n, 860), 0.4)


def grenades():
    n = int(0.3 * RATE)
    save("pin", click(0.0, n, 2400) + click(0.07, n, 1700) * 0.6, 0.3)
    n = int(0.16 * RATE)
    t = np.arange(n) / RATE
    save("bounce", np.sin(2 * np.pi * 1180 * t) * fade(n, 0.018) + noise(0.16, 400, 4000) * fade(n, 0.01), 0.4)
    n = int(2.2 * RATE)
    t = np.arange(n) / RATE
    boom = np.sin(2 * np.pi * (34 * t + 3.5 * (1 - np.exp(-t * 16)))) * fade(n, 0.32) * 2.2
    rubble = noise(2.2, 300, 5000) * np.exp(-((t - 0.5) / 0.35) ** 2) * 0.14
    save("explosion", noise(2.2, 60, 7000) * fade(n, 0.06) * 2.2 + noise(2.2, 40, 700) * fade(n, 0.4) * 1.3 + boom + rubble, 0.95)
    n = int(1.1 * RATE)
    save("flashbang", noise(1.1, 500, 14000) * fade(n, 0.03) * 2.4 + noise(1.1, 80, 1500) * fade(n, 0.12), 0.9)
    n = int(3.5 * RATE)
    t = np.arange(n) / RATE
    save("ears", np.sin(2 * np.pi * 3150 * t) * np.exp(-t / 1.1) * np.minimum(1, t * 20), 0.22)
    n = int(3.0 * RATE)
    t = np.arange(n) / RATE
    save("hiss", noise(3.0, 2200, 12000) * np.minimum(1, t * 12) * np.exp(-t / 1.1), 0.4)
    n = int(0.5 * RATE)
    t = np.arange(n) / RATE
    cough = np.exp(-((t - 0.05) / 0.035) ** 2) + 0.7 * np.exp(-((t - 0.27) / 0.05) ** 2)
    save("cough", (noise(0.5, 250, 1800) + 0.6 * np.sign(np.sin(2 * np.pi * 125 * t))) * cough, 0.4)


def lift():
    """The lift's ride (TowerLift.FLT_RIDE_SECONDS): a hum that rises and falls, and a bell at the end."""
    n = int(5.4 * RATE)
    t = np.arange(n) / RATE
    ride = np.clip(np.sin(np.pi * np.clip(t / 4.5, 0, 1)), 0, 1)
    turn = 2 * np.pi * np.cumsum(60 + 70 * ride) / RATE
    hum = (np.sin(turn) + 0.4 * np.sin(2 * turn) + 0.2 * np.sin(5 * turn)) * 0.4 * ride ** 0.4
    wind = noise(5.4, 200, 1500) * 0.35 * ride
    bell = np.where(t > 4.5, np.sin(2 * np.pi * 1320 * t) * np.exp(-(t - 4.5).clip(0) / 0.25) * 0.6, 0.0)
    save("lift", hum + wind + bell, 0.45)


def hurt():
    """You are hit: a dull thud."""
    n = int(0.25 * RATE)
    t = np.arange(n) / RATE
    save("hurt", np.sin(2 * np.pi * (70 * t + 1.5 * (1 - np.exp(-t * 40)))) * fade(n, 0.05) * 1.3 + noise(0.25, 100, 900) * fade(n, 0.03), 0.7)


def alarm():
    """Two tones, once; Mission plays it again."""
    n = int(1.2 * RATE)
    t = np.arange(n) / RATE
    tone = np.where(t < 0.6, 620, 466)
    save("alarm", np.sign(np.sin(2 * np.pi * np.cumsum(tone) / RATE)) * 0.3 * np.minimum(1, (1.2 - t) * 12) + 0.0, 0.3)


def done():
    """The computer has given up what it had."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for i, f in enumerate((660, 880, 1320)):
        s = t - i * 0.13
        out += np.where(s > 0, np.sin(2 * np.pi * f * s) * np.exp(-s.clip(0) / 0.14), 0.0)
    save("done", out, 0.4)


def button():
    """A button held long enough: a click and a short tone."""
    n = int(0.35 * RATE)
    t = np.arange(n) / RATE
    save("button", click(0.0, n, 520) + np.sin(2 * np.pi * 740 * t) * fade(n, 0.07) * 0.5, 0.4)


def dream():
    """You leave one body for another: a breath that rushes up, and a low bell where it lands."""
    n = int(0.9 * RATE)
    t = np.arange(n) / RATE
    rush = noise(0.9, 250, 2600) * np.exp(-((t - 0.17) / 0.09) ** 2)
    rise = np.sin(2 * np.pi * (140 * t + 420 * t ** 2)) * np.exp(-((t - 0.2) / 0.1) ** 2) * 0.6
    s = (t - 0.27).clip(0)
    bell = sum(np.sin(2 * np.pi * f * s) * np.exp(-s / d) * a for f, d, a in ((196, 0.22, 0.6), (293, 0.16, 0.35), (587, 0.08, 0.2)))
    save("dream", rush * 0.9 + rise + bell, 0.5)


def wonder():
    """A guard begins to wonder: two soft low notes, the second higher."""
    n = int(0.5 * RATE)
    t = np.arange(n) / RATE
    s = (t - 0.14).clip(0)
    save("wonder", np.sin(2 * np.pi * 247 * t) * np.exp(-t / 0.09) + np.where(t > 0.14, np.sin(2 * np.pi * 311 * s) * np.exp(-s / 0.12), 0.0), 0.35)


def learn():
    """A guard knows you are there: a short, hard, falling chord."""
    n = int(0.6 * RATE)
    t = np.arange(n) / RATE
    save("learn", sum(np.sin(2 * np.pi * (f * t - 40 * t ** 2)) for f in (415, 587, 880)) * np.exp(-t / 0.14) * np.minimum(1, t * 200), 0.45)


def copying():
    """A screen at work while you hold the key: quick quiet blips over a low hum, a second long, so that it can go round."""
    n = int(1.0 * RATE)
    t = np.arange(n) / RATE
    out = np.sin(2 * np.pi * 110 * t) * 0.12
    for i in range(12):
        s = t - i / 12
        out += np.where(s > 0, np.sin(2 * np.pi * (880, 1175, 988, 1319, 784)[i * 7 % 5] * s) * np.exp(-s.clip(0) / 0.02), 0.0) * 0.5
    save("copying", out, 0.25)


def power_down():
    """A screen goes off for good: a crackle, and a tone that sinks away."""
    n = int(0.9 * RATE)
    t = np.arange(n) / RATE
    crackle = np.random.default_rng(3).standard_normal(n) * (np.floor(t / 0.07) % 2 == 0) * (t < 0.45) * 0.25
    save("power_down", crackle + np.sin(2 * np.pi * (520 * t - 260 * t ** 2)) * np.exp(-t / 0.3) * np.minimum(1, t * 60), 0.4)


def radio():
    """A guard's radio: a click, a voice nobody could make out, a click."""
    n = int(0.9 * RATE)
    t = np.arange(n) / RATE
    words = np.sign(np.sin(2 * np.pi * (135 * t + 1.5 * np.sin(2 * np.pi * 2.3 * t)))) * (np.sin(2 * np.pi * 4.7 * t) > -0.35)
    talk = (t > 0.1) & (t < 0.75)
    save("radio", np.convolve(words, np.ones(18) / 18, "same") * talk * 0.5 + np.random.default_rng(11).normal(0, 0.16, n) * (t > 0.05) * (t < 0.8) + click(0.02, n, 1400) * 0.7 + click(0.8, n, 1100) * 0.7, 0.3)


def rotor():
    """The gunship: 12 beats of its blades and the engine's whine, as long as the whole turns, so that it loops."""
    beats, every = 12, 0.0875
    n = int(beats * every * RATE)
    t = np.arange(n) / RATE
    into = (t % every) / every
    beat = np.exp(-into * 5.0) * np.minimum(1, into * 25)
    rush = noise(n / RATE + 0.01, 80, 900)[:n]
    k = int(0.05 * RATE)
    ramp = np.linspace(0, 1, k)
    rush[:k] = rush[:k] * ramp + rush[-k:] * (1 - ramp)
    whine = sum(np.sin(2 * np.pi * round(f * n / RATE) / (n / RATE) * t) * a for f, a in ((410, 0.06), (823, 0.04), (1650, 0.02)))
    sound = np.tanh(rush * (0.25 + 1.6 * beat) + np.sin(2 * np.pi * round(46 * n / RATE) / (n / RATE) * t) * beat * 0.9 + whine)
    with wave.open(os.path.join(OUT, "rotor.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((sound / np.max(np.abs(sound)) * 0.6 * 32767).astype("<i2").tobytes())


def class_guns():
    """The guns of the classes (drow/classes)."""
    bang("minigun", 0.3, (0.012, 1.3), (0.045, 1.4), (0.05, 1.3), 62, (0.07, 0.15), 0.6)
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    save("burst", noise(0.3, 300, 3200) * fade(n, 0.02) * 1.3 + np.sin(2 * np.pi * 95 * t) * fade(n, 0.03) * 0.6 + click(0.04, n, 1300) * 0.15, 0.36)
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    save("launcher", np.sin(2 * np.pi * (95 * t + 2.5 * (1 - np.exp(-t * 30)))) * fade(n, 0.09) * 1.8 + noise(0.7, 150, 1800) * fade(n, 0.05) * 1.2 + noise(0.7, 800, 5000) * fade(n, 0.2) * 0.12, 0.75)
    n = int(0.4 * RATE)
    t = np.arange(n) / RATE
    save("crossbow", np.sin(2 * np.pi * (170 * t + 1.2 * (1 - np.exp(-t * 60)))) * fade(n, 0.05) + noise(0.4, 400, 3000) * fade(n, 0.012) * 0.8, 0.3)
    n = int(1.6 * RATE)
    t = np.arange(n) / RATE
    creak = noise(1.6, 300, 1500) * (np.sin(2 * np.pi * 34 * t) > 0.6) * np.exp(-((t - 0.52) / 0.2) ** 2) * 0.3
    save("crossbow_draw", click(0.2, n, 500) * 0.5 + creak + click(0.76, n, 380) * 1.2 + click(1.41, n, 900) * 0.7, 0.35)
    n = int(0.6 * RATE)
    t = np.arange(n) / RATE
    crackle = noise(0.6, 1500, 12000) * (np.random.default_rng(5).random(n // 220 + 1).repeat(220)[:n] > 0.45) * fade(n, 0.12)
    save("arc", crackle * 1.4 + np.sign(np.sin(2 * np.pi * 110 * t)) * fade(n, 0.1) * 0.6 + noise(0.6, 900, 9000) * fade(n, 0.012) * 1.5, 0.6)
    # The minigun's barrels turning, a second that goes round.
    n = RATE
    t = np.arange(n) / RATE
    save_round("barrels", sum(np.sin(2 * np.pi * f * t) * a for f, a in ((90, 0.5), (270, 0.3), (540, 0.25), (1080, 0.1))) * (0.8 + 0.2 * np.sin(2 * np.pi * 30 * t)), 0.3)


def abilities():
    """What the classes can do: standing fast, vanishing, healing all round, the shockwave; and one that isn't ready."""
    n = int(1.0 * RATE)
    t = np.arange(n) / RATE
    save("stand_fast", np.sin(2 * np.pi * (48 * t + 1.5 * (1 - np.exp(-t * 20)))) * fade(n, 0.2) * 1.5 + click(0.0, n, 300) * 1.2 + click(0.12, n, 220) * 1.4 + sum(np.sin(2 * np.pi * f * t) for f in (110, 165)) * np.minimum(1, t * 5) * fade(n, 0.3) * 0.5, 0.6)
    save("vanish", noise(1.0, 1500, 7000) * np.exp(-((t - 0.25) / 0.16) ** 2) * 0.6 + np.sin(2 * np.pi * (900 * t - 380 * t ** 2)) * np.exp(-t / 0.25) * 0.35, 0.35)
    s = (t - 0.1).clip(0)
    save("heal", sum(np.sin(2 * np.pi * f * s) * np.exp(-s / d) * a for f, d, a in ((392, 0.35, 0.5), (523, 0.3, 0.45), (784, 0.25, 0.3))) + noise(1.0, 2000, 9000) * np.exp(-((t - 0.12) / 0.07) ** 2) * 0.25, 0.45)
    save("shockwave", np.sin(2 * np.pi * (40 * t + 3 * (1 - np.exp(-t * 14)))) * fade(n, 0.2) * 1.8 + noise(1.0, 1200, 11000) * (np.random.default_rng(6).random(n // 300 + 1).repeat(300)[:n] > 0.5) * fade(n, 0.2), 0.75)


def magic():
    """Spells: a fire bolt leaving and bursting, the healing pulse, the blink, and not enough mana."""
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    save("fire_cast", noise(0.7, 250, 2600) * np.minimum(1, t * 25) * fade(n, 0.16) * 1.3 + np.sin(2 * np.pi * (210 * t - 110 * t ** 2)) * fade(n, 0.12) * 0.6 + noise(0.7, 2500, 9000) * fade(n, 0.07) * 0.4, 0.5)
    n = int(1.1 * RATE)
    t = np.arange(n) / RATE
    save("fire_burst", np.sin(2 * np.pi * (52 * t + 2.0 * (1 - np.exp(-t * 26)))) * fade(n, 0.12) * 1.5 + noise(1.1, 120, 2200) * fade(n, 0.13) * 1.4 + noise(1.1, 1500, 8000) * (np.random.default_rng(8).random(n // 260 + 1).repeat(260)[:n] > 0.7) * fade(n, 0.3) * 0.5, 0.65)
    s = (t - 0.04).clip(0)
    save("pulse", sum(np.sin(2 * np.pi * f * s) * np.exp(-s / d) * a for f, d, a in ((523, 0.28, 0.5), (659, 0.24, 0.4), (1047, 0.18, 0.25))) + np.sin(2 * np.pi * 131 * t) * np.minimum(1, t * 12) * fade(n, 0.2) * 0.5, 0.4)
    n = int(0.45 * RATE)
    t = np.arange(n) / RATE
    save("blink", noise(0.45, 400, 5000) * np.exp(-((t - 0.1) / 0.055) ** 2) + np.sin(2 * np.pi * (700 * t - 900 * t ** 2)) * np.exp(-((t - 0.1) / 0.08) ** 2) * 0.5 + np.sin(2 * np.pi * 65 * t) * fade(n, 0.07) * 0.9, 0.45)
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    save("fizzle", noise(0.3, 1500, 6000) * fade(n, 0.05) * 0.5 + np.sin(2 * np.pi * (240 * t - 260 * t ** 2)) * fade(n, 0.08) * 0.7, 0.25)


def dark():
    """A lamp that breaks, the lights coming on again, looking another way, and sensing life."""
    n = int(0.5 * RATE)
    t = np.arange(n) / RATE
    bits = sum(np.sin(2 * np.pi * f * t) * np.exp(-((t - at).clip(0)) / 0.05) * (t > at) * a for f, at, a in ((3900, 0.0, 0.4), (5300, 0.03, 0.3), (4600, 0.09, 0.25), (6100, 0.16, 0.18), (3500, 0.22, 0.12)))
    save("lamp_breaks", noise(0.5, 2500, 12000) * fade(n, 0.05) + bits, 0.5)
    n = int(0.9 * RATE)
    t = np.arange(n) / RATE
    hum = (np.sin(2 * np.pi * 100 * t) + 0.5 * np.sin(2 * np.pi * 300 * t)) * np.minimum(1, t * 5) * np.exp(-((t - 0.3).clip(0)) / 0.2) * 0.5
    save("lights_on", np.sin(2 * np.pi * 85 * t) * fade(n, 0.05) * 1.2 + noise(0.9, 800, 5000) * fade(n, 0.012) + hum, 0.5)
    n = int(0.22 * RATE)
    t = np.arange(n) / RATE
    save("sight_on", np.sin(2 * np.pi * (380 * t + 900 * t ** 2)) * np.sin(np.pi * t / 0.22) ** 2, 0.3)
    save("sight_off", np.sin(2 * np.pi * (700 * t - 900 * t ** 2)) * np.sin(np.pi * t / 0.22) ** 2, 0.25)
    n = int(1.1 * RATE)
    t = np.arange(n) / RATE
    beat = sum(np.sin(2 * np.pi * 52 * (t - at)) * np.exp(-((t - at).clip(0)) / 0.07) * (t > at) * a for at, a in ((0.02, 1.0), (0.3, 0.7)))
    save("sense_life", beat + np.sin(2 * np.pi * 392 * t) * np.sin(np.pi * t / 1.1) ** 2 * 0.2, 0.5)


def plates():
    """A bullet on body armour, and the armour cracking."""
    n = int(0.3 * RATE)
    t = np.arange(n) / RATE
    ring = sum(np.sin(2 * np.pi * f * t) * a * fade(n, d) for f, a, d in ((740, 0.7, 0.05), (1180, 0.5, 0.04), (1930, 0.25, 0.025)))
    save("plate", ring + noise(0.3, 300, 3500) * fade(n, 0.01), 0.55)
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    late = lambda at, d: np.exp(-((t - at).clip(0)) / d) * (t >= at)
    snap = noise(0.7, 400, 6000) * (late(0.0, 0.03) * 1.4 + late(0.05, 0.02) * 0.8 + late(0.42, 0.03) * 0.5)
    save("plates_crack", snap + np.sin(2 * np.pi * 95 * t) * fade(n, 0.07) * 1.2 + np.sin(2 * np.pi * 620 * t) * late(0.42, 0.06) * 0.35, 0.75)


def suppressors():
    """The Suppressors': lightning and the wand filling again, something thrown, foam, thorns, the slow, a disease coming out, and the brain jammer."""
    n = int(0.8 * RATE)
    t = np.arange(n) / RATE
    crackle = noise(0.8, 2200, 14000) * (np.random.default_rng(11).random(n // 160 + 1).repeat(160)[:n] > 0.55) * fade(n, 0.16)
    save("lightning", noise(0.8, 700, 12000) * fade(n, 0.014) * 1.8 + crackle * 1.2 + np.sin(2 * np.pi * (70 * t + 2.0 * (1 - np.exp(-t * 22)))) * fade(n, 0.12) * 1.1, 0.6)
    n = int(2.2 * RATE)
    t = np.arange(n) / RATE
    save("wand_charge", np.sin(2 * np.pi * (180 * t + 110 * t ** 2)) * np.minimum(1, t * 2) * np.minimum(1, (2.1 - t).clip(0) * 6) * (0.7 + 0.3 * np.sin(2 * np.pi * 11 * t)) + noise(2.2, 4000, 12000) * (t / 2.2) ** 2 * np.minimum(1, (2.1 - t).clip(0) * 6) * 0.25, 0.25)
    n = int(0.35 * RATE)
    t = np.arange(n) / RATE
    save("lob", noise(0.35, 300, 2500) * np.sin(np.pi * t / 0.35) ** 2, 0.3)
    n = int(1.4 * RATE)
    t = np.arange(n) / RATE
    bubbles = np.random.default_rng(12).random(n // 900 + 1).repeat(900)[:n]
    save("foam", noise(1.4, 500, 4500) * np.minimum(1, t * 30) * fade(n, 0.35) * (0.4 + bubbles) + np.sin(2 * np.pi * (150 + 160 * bubbles) * t) * fade(n, 0.3) * 0.4, 0.45)
    save("snare", noise(1.4, 200, 1800) * np.minimum(1, t * 12) * fade(n, 0.25) * (0.3 + (bubbles > 0.5)) + np.sin(2 * np.pi * (70 * t + 25 * t ** 2)) * np.minimum(1, t * 8) * fade(n, 0.4) * 0.8, 0.45)
    save("slow", np.sin(2 * np.pi * (420 * t - 120 * t ** 2)) * np.minimum(1, t * 15) * fade(n, 0.45) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t)) + np.sin(2 * np.pi * (210 * t - 60 * t ** 2)) * fade(n, 0.5) * 0.6, 0.4)
    save("disease", noise(1.4, 150, 1400) * np.minimum(1, t * 6) * fade(n, 0.45) * (0.5 + 0.5 * np.sin(2 * np.pi * 5 * t)) + np.sin(2 * np.pi * 62 * t) * np.minimum(1, t * 6) * fade(n, 0.5) * 0.7, 0.45)
    n = RATE
    t = np.arange(n) / RATE
    save("jammer", np.sin(2 * np.pi * (2600 * t + 30 * np.sin(2 * np.pi * 13 * t))) * np.sin(np.pi * t) ** 2 * 0.4 + np.sin(2 * np.pi * 120 * t) * fade(n, 0.1) * 0.8, 0.2)


def necromancy():
    """Somebody getting up who shouldn't, a whole room of them, life or magic pulled out of somebody, and a pet taken back in."""
    n = int(1.6 * RATE)
    t = np.arange(n) / RATE
    groan = np.sin(2 * np.pi * (48 * t + 14 * t ** 2)) + 0.5 * np.sin(2 * np.pi * (97 * t + 27 * t ** 2) + 2.0 * np.sin(2 * np.pi * 6 * t))
    swell = np.minimum(1, t * 1.6) * np.minimum(1, (1.6 - t).clip(0) * 3)
    save("raise", groan * swell + noise(1.6, 120, 900) * swell * 0.5 * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t)), 0.45)
    n = int(2.4 * RATE)
    t = np.arange(n) / RATE
    swell = np.minimum(1, t * 0.9) * np.minimum(1, (2.4 - t).clip(0) * 2)
    choir = sum(np.sin(2 * np.pi * f * t + 3.0 * np.sin(2 * np.pi * (4.5 + f * 0.004) * t)) for f in (65, 98, 131, 155, 233)) / 3.0
    save("raise_room", choir * swell + noise(2.4, 80, 700) * swell * 0.6 + np.sin(2 * np.pi * 40 * t) * fade(n, 0.5), 0.55)
    n = int(0.6 * RATE)
    t = np.arange(n) / RATE
    save("tap", noise(0.6, 600, 5000) * (t / 0.6) ** 1.5 * np.minimum(1, (0.6 - t) * 12) * 0.8 + np.sin(2 * np.pi * (700 * t - 420 * t ** 2)) * np.sin(np.pi * t / 0.6) * 0.6, 0.35)
    n = int(1.0 * RATE)
    t = np.arange(n) / RATE
    save("absorb", noise(1.0, 200, 2600) * t ** 2 * np.minimum(1, (1.0 - t) * 10) + np.sin(2 * np.pi * (110 * t + 130 * t ** 2)) * np.sin(np.pi * t) * 0.7, 0.4)


def boss():
    """The Chairman: waking, the barrels' wind-up, vents, recharging, breaking open, setting off, the blade going up, and the end. Dice of its own, so the others stay as they are."""
    dice = np.random.default_rng(41)

    def hiss(seconds, low, high):
        n = int(seconds * RATE)
        f = np.fft.rfftfreq(n, 1.0 / RATE)
        out = np.fft.irfft(np.exp(2j * np.pi * dice.random(f.size)) * ((f > low) & (f < high)), n)
        return out / np.max(np.abs(out))

    def sweep(t, start, end, seconds):
        return np.cumsum(start + (end - start) * np.clip(t / seconds, 0, 1)) / RATE

    def time(seconds):
        n = int(seconds * RATE)
        return n, np.arange(n) / RATE

    n, t = time(1.6)
    growl = np.sign(np.sin(2 * np.pi * sweep(t, 46, 70, 1.3))) * 0.5 + np.sin(2 * np.pi * sweep(t, 92, 140, 1.3)) * 0.5
    save("boss_wakes", growl * np.minimum(1, t * 3) * np.minimum(1, (1.6 - t) * 4) + hiss(1.6, 200, 1500) * np.exp(-((t - 1.1) / 0.08) ** 2), 0.65)
    n, t = time(1.1)
    save("boss_winds", (np.sin(2 * np.pi * sweep(t, 120, 880, 1.05)) + 0.5 * np.sin(2 * np.pi * sweep(t, 240, 1760, 1.05))) * (0.25 + 0.75 * t / 1.1) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * sweep(t, 6, 30, 1.05)))), 0.6)
    n, t = time(2.6)
    save("boss_vents", hiss(2.6, 1200, 9000) * np.minimum(1, t * 25) * fade(n, 0.9) + np.sin(2 * np.pi * 85 * t) * fade(n, 0.08) * 1.5, 0.6)
    n, t = time(5.6)
    save("boss_charges", (np.sin(2 * np.pi * 100 * t) + 0.6 * np.sign(np.sin(2 * np.pi * 50 * t)) * (0.5 + 0.5 * np.sin(2 * np.pi * 9 * t)) + 0.3 * np.sin(2 * np.pi * sweep(t, 300, 900, 5.6))) * np.minimum(1, t * 6), 0.4)
    n, t = time(1.5)
    save("boss_breaks", hiss(1.5, 150, 7000) * fade(n, 0.12) * 1.5 + np.sin(2 * np.pi * sweep(t, 110, 35, 0.8)) * fade(n, 0.4) * 1.5 + hiss(1.5, 800, 5000) * np.exp(-((t - 0.45) / 0.05) ** 2), 0.85)
    n, t = time(0.9)
    save("boss_rushes", (np.sign(np.sin(2 * np.pi * sweep(t, 60, 150, 0.7))) * 0.5 + np.sin(2 * np.pi * sweep(t, 180, 420, 0.7))) * np.minimum(1, t * 10) * np.minimum(1, (0.9 - t) * 6), 0.7)
    n, t = time(0.6)
    save("boss_raises", hiss(0.6, 2500, 9000) * np.sin(np.pi * np.clip(t / 0.5, 0, 1)) ** 2 * 0.8 + np.sin(2 * np.pi * sweep(t, 700, 1900, 0.45)) * np.minimum(1, t * 8) * fade(n, 0.3) * 0.6, 0.55)
    n, t = time(2.4)
    save("boss_dies", (np.sin(2 * np.pi * sweep(t, 320, 28, 2.1)) + 0.5 * np.sign(np.sin(2 * np.pi * sweep(t, 160, 14, 2.1)))) * np.minimum(1, (2.4 - t) * 2) + hiss(2.4, 100, 2500) * np.exp(-((t - 2.0) / 0.06) ** 2) * 1.5, 0.7)


def save_round(name, sound, loud):
    """One that goes round and round: no fading out at its end."""
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((sound / np.max(np.abs(sound)) * loud * 32767).astype("<i2").tobytes())


os.makedirs(OUT, exist_ok=True)
rifle()
impact()
reload()
lift()
hurt()
alarm()
done()
rotor()
dream()
wonder()
learn()
button()
guns()
loading()
grenades()
copying()
power_down()
class_guns()
abilities()
magic()
radio()
dark()
plates()
suppressors()
necromancy()
boss()
