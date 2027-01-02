#!/usr/bin/env python3
"""Synthesises every sound in godot/assets/audio from scratch (no samples, so no
licences). Deterministic. Needs numpy and ffmpeg. Run from the repo root:

    python3 tools/make_sounds.py

Loops are built circularly (filtering by FFT, events wrapped around the end), so
they repeat without a click."""
import os, subprocess, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "audio")
rng = np.random.default_rng(7)


def shaped_noise(n, curve):
    """Circular noise whose spectrum is `curve(frequency)`."""
    f = np.fft.rfftfreq(n, 1 / SR)
    spec = np.fft.rfft(rng.standard_normal(n)) * curve(np.maximum(f, 0.01))
    x = np.fft.irfft(spec, n)
    return x / np.sqrt(np.mean(x ** 2))


def band(lo, hi, order=4):
    return lambda f: 1 / np.sqrt((1 + (lo / f) ** order) * (1 + (f / hi) ** order))


def slow(n, period, depth):
    """Circular slow wander around 1, no faster than `period` seconds."""
    x = shaped_noise(n, lambda f: ((f > 0.02) & (f <= max(1.0 / period, 1.5 * SR / n))) * 1.0)
    return np.clip(1 + depth * x, 0.05, 3)


def add(buf, at, x):
    buf[(at + np.arange(len(x))) % len(buf)] += x


def tone(freqs, amp):
    return np.sin(2 * np.pi * np.cumsum(freqs) / SR) * amp


def t(sec):
    return np.arange(int(sec * SR)) / SR


def fade(x, a=0.004, b=0.02):
    n, m = int(a * SR), int(b * SR)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def stream():
    n = 12 * SR
    x = 0.30 * shaped_noise(n, band(250, 900, 3)) * slow(n, 0.7, 0.25)
    x += 0.10 * shaped_noise(n, band(1200, 4000, 3)) * slow(n, 0.35, 0.35)
    for _ in range(1500):   # small bubbles: damped, slightly rising
        d = t(rng.uniform(0.02, 0.09))
        f = np.exp(rng.uniform(np.log(380), np.log(2100)))
        b = tone(f * (1 + rng.uniform(0.5, 3.0) * d), np.exp(-d * rng.uniform(45, 110)))
        add(x, rng.integers(n), fade(b, 0.002, 0.004) * 0.9 * rng.uniform(0.1, 1) ** 2)
    return x


def wind():
    n = 16 * SR
    x = shaped_noise(n, lambda f: band(90, 420, 3)(f) / np.sqrt(f)) * slow(n, 3.0, 0.45)
    return x + 0.35 * shaped_noise(n, band(1200, 5000, 3)) * slow(n, 2.0, 0.5) ** 2   # leaves


def rain():
    n = 10 * SR
    x = 0.5 * shaped_noise(n, band(900, 7000, 3)) * slow(n, 1.0, 0.08)
    x += 0.2 * shaped_noise(n, band(150, 600, 3))
    for _ in range(2200):
        d = t(rng.uniform(0.006, 0.025))
        f = rng.uniform(900, 4200)
        add(x, rng.integers(n), tone(f + 0 * d, np.exp(-d * 260)) * 1.6 * rng.uniform(0.1, 1) ** 2)
    return x


def crickets():
    n = 12 * SR
    x = np.zeros(n)
    for f, period, pulses, amp, off in [(4150, 0.75, 4, 1.0, 0.0), (4480, 1.0, 3, 0.55, 0.31), (3820, 1.5, 7, 0.4, 0.8)]:
        for k in range(int(round(n / SR / period))):
            a = amp * rng.uniform(0.75, 1.0)
            for p in range(pulses):
                d = t(0.028)
                add(x, int((off + k * period + p * 0.043) * SR) % n,
                    a * np.sin(np.pi * d / 0.028) ** 2 * np.sin(2 * np.pi * f * d))
    return x


def fire():
    n = 8 * SR
    x = 0.12 * shaped_noise(n, band(60, 300, 3)) * slow(n, 0.4, 0.4)
    x += 0.03 * shaped_noise(n, band(1500, 6000, 3))
    for _ in range(130):
        d = t(rng.uniform(0.004, 0.03))
        add(x, rng.integers(n), rng.standard_normal(len(d)) * np.exp(-d * rng.uniform(150, 500)) * 1.6 * rng.uniform(0.1, 1) ** 2)
    return x


def whistle(points, dur, amp_env, vib=0.0):
    d = t(dur)
    f = np.interp(d / dur, [p[0] for p in points], [p[1] for p in points])
    f = f * (1 + vib * np.sin(2 * np.pi * 28 * d))
    a = np.interp(d / dur, [p[0] for p in amp_env], [p[1] for p in amp_env])
    ph = 2 * np.pi * np.cumsum(f) / SR
    return fade((np.sin(ph) + 0.12 * np.sin(2 * ph)) * a, 0.006, 0.012)


def gap(s):
    return np.zeros(int(s * SR))


def warbler():
    """A Japanese bush warbler: a long swelling whistle, then a quick flourish."""
    return np.concatenate([
        whistle([(0, 1850), (1, 1870)], 0.95, [(0, 0), (0.5, 0.35), (0.95, 0.9), (1, 0)]), gap(0.03),
        whistle([(0, 2100), (0.4, 3900), (1, 3100)], 0.11, [(0, 0.6), (0.5, 1), (1, 0.2)]), gap(0.015),
        whistle([(0, 4300), (1, 2500)], 0.12, [(0, 1), (1, 0.3)]), gap(0.01),
        whistle([(0, 2300), (0.3, 3300), (1, 2050)], 0.24, [(0, 0.5), (0.3, 1), (1, 0)])])


def sparrow():
    out = []
    for _ in range(4):
        f = rng.uniform(3600, 4600)
        out += [whistle([(0, f * 1.25), (0.35, f * 0.85), (1, f * 1.1)], rng.uniform(0.06, 0.1), [(0, 0.3), (0.4, 1), (1, 0)]),
                gap(rng.uniform(0.09, 0.22))]
    return np.concatenate(out)


def tit():
    out = []
    for _ in range(3):
        out += [whistle([(0, 4700), (1, 4600)], 0.10, [(0, 0), (0.2, 1), (1, 0.1)]), gap(0.04),
                whistle([(0, 3500), (1, 3400)], 0.13, [(0, 0), (0.2, 0.9), (1, 0)]), gap(0.07)]
    return np.concatenate(out)


def trill():
    return whistle([(0, 3000), (0.5, 3500), (1, 2700)], 0.75, [(0, 0), (0.2, 0.8), (0.7, 1), (1, 0)], 0.09)


def step_dirt():
    n = int(0.24 * SR)
    x = np.zeros(n)
    for at, a in [(0.0, 1.0), (rng.uniform(0.07, 0.1), 0.55)]:   # heel, then toe
        d = t(0.13)
        k = int(at * SR)
        s = shaped_noise(len(d), band(120, rng.uniform(700, 1100), 3)) * np.exp(-d * 45)
        for _ in range(14):   # gravel
            i = rng.integers(0, len(d) - 200)
            s[i:i + 200] += rng.standard_normal(200) * np.exp(-np.arange(200) / 35) * rng.uniform(0.1, 0.7)
        x[k:k + len(d)] += a * fade(s, 0.003)
    return x


def step_wood():
    d = t(0.22)
    k = rng.uniform(0.93, 1.07)
    x = sum(a * np.sin(2 * np.pi * f * k * d) * np.exp(-d * q) for f, a, q in
            [(150, 0.8, 30), (265, 1.0, 38), (470, 0.6, 55), (820, 0.3, 85)])
    return fade(x + 0.35 * shaped_noise(len(d), band(200, 1800, 3)) * np.exp(-d * 90), 0.002)


def door():
    d = t(0.62)
    x = 0.5 * shaped_noise(len(d), band(180, 1100, 3)) * np.sin(np.pi * d / 0.62) ** 0.6 * (1 + 0.5 * np.sin(2 * np.pi * 21 * d))
    return np.concatenate([fade(x, 0.03, 0.03), 1.6 * step_wood()])


def note(f, dur=0.7):
    """A soft wooden bar."""
    d = t(dur)
    return fade(np.sin(2 * np.pi * f * d) * np.exp(-d * 7) + 0.25 * np.sin(2 * np.pi * f * 3.95 * d) * np.exp(-d * 28), 0.003)


def tune(notes, step):
    x = np.zeros(int((step * len(notes) + 0.8) * SR))
    for i, f in enumerate(notes):
        y = note(f)
        k = int(i * step * SR)
        x[k:k + len(y)] += y
    return x


def sizzle():
    d = t(0.7)
    return fade(shaped_noise(len(d), band(2200, 8000, 3)) * (np.exp(-d * 6) + 0.1) * slow(len(d), 0.05, 0.3), 0.01, 0.1)


def plop():
    d = t(0.32)
    return fade(tone(300 + 520 * np.exp(-((d - 0.07) / 0.05) ** 2), np.exp(-d * 17))
                + 0.12 * shaped_noise(len(d), band(500, 2500, 3)) * np.exp(-d * 40), 0.004, 0.05)


def splash():
    d = t(0.75)
    x = 0.5 * shaped_noise(len(d), band(500, 3600, 3)) * np.minimum(d / 0.02, 1) * np.exp(-d * 8)
    for _ in range(26):   # drops falling back
        e = t(rng.uniform(0.02, 0.06))
        b = tone(rng.uniform(500, 1900) * (1 + 3 * e), np.exp(-e * 70)) * rng.uniform(0.1, 0.6)
        k = int(rng.uniform(0.05, 0.6) * SR)
        x[k:k + len(e)] += fade(b, 0.002, 0.004)
    return fade(x, 0.003, 0.1)


def shave():
    """A plane along a board."""
    d = t(0.62)
    return fade(shaped_noise(len(d), band(700, 5200, 3)) * np.sin(np.pi * np.minimum(d / 0.55, 1)) ** 0.7 * slow(len(d), 0.02, 0.35), 0.03, 0.1)


def page():
    d = t(0.34)
    return fade(shaped_noise(len(d), band(1800, 9000, 3)) * (np.exp(-((d - 0.10) / 0.05) ** 2) + 0.5 * np.exp(-((d - 0.24) / 0.03) ** 2)), 0.01, 0.05)


def tap():
    d = t(0.06)
    return fade(np.sin(2 * np.pi * 720 * d) * np.exp(-d * 90) + 0.4 * np.sin(2 * np.pi * 1500 * d) * np.exp(-d * 160), 0.002)


def pluck(f, sec, buzz=0.5):
    """A shamisen string (Karplus-Strong), struck by a plectrum that also hits the skin."""
    n = int(sec * SR)
    period = SR / f - 0.38      # the loss filter below adds the rest
    k = int(period)
    frac = period - k
    line = rng.uniform(-1, 1, k + 1)
    line = np.convolve(line, [0.35, 0.65], "same")
    x = np.zeros(n)
    keep = 0.9945 ** (440.0 / f) ** 0.5
    x[:k + 1] = line
    for i in range(k + 1, n, k):       # a period at a time
        j = np.arange(i, min(i + k, n))
        a = x[j - k] * (1 - frac) + x[j - k - 1] * frac
        b = x[j - k - 1] * (1 - frac) + x[np.maximum(j - k - 2, 0)] * frac
        x[j] = keep * (0.62 * a + 0.38 * b)
    d = t(sec)
    x = x + buzz * 0.35 * np.tanh(4 * x) * np.exp(-d * 7)      # the low string rattles on the neck
    knock = shaped_noise(len(d), band(260, 1500, 3)) * np.exp(-d * 70)
    return fade(x * np.exp(-d * 1.6) + 0.22 * knock, 0.001, 0.05)


# The in scale on D: D E-flat G A B-flat.
IN = {"d": 146.83, "a": 220.0, "b": 233.08, "D": 293.66, "E": 311.13, "G": 392.0, "A": 440.0, "B": 466.16, "H": 587.33, "I": 622.25}


def song(beat, bars):
    """A looping tune: each bar a string of notes, one a half beat; '-' rests, '+' a low string under it."""
    notes = [c for b in bars for c in b.replace(" ", "")]
    steps = []
    for c in notes:
        if c == "+":
            steps[-1] += "+"
        else:
            steps.append(c)
    step = int(beat * SR / 2)
    x = np.zeros(step * len(steps))
    for i, c in enumerate(steps):
        if c[0] == "-":
            continue
        late = int(rng.uniform(0, 0.012) * SR)
        add(x, i * step + late, pluck(IN[c[0]] * (1 + rng.uniform(-0.0015, 0.0015)), 1.9, 0.9 if c[0] in "dab" else 0.4) * rng.uniform(0.75, 1))
        if len(c) > 1:
            add(x, i * step, pluck(IN["d"], 2.4, 1.0) * 0.6)
    room = np.fft.irfft(np.fft.rfft(x) * band(70, 6500, 2)(np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 0.01)), len(x))
    return room + 0.16 * np.roll(room, int(0.061 * SR)) + 0.09 * np.roll(room, int(0.113 * SR))


def taiko():
    d = t(1.5)
    x = np.sin(2 * np.pi * (72 * d + 2.4 * (1 - np.exp(-d * 16)))) * np.exp(-d * 4.2)
    x += 0.35 * np.sin(2 * np.pi * 121 * d) * np.exp(-d * 9) + 0.5 * shaped_noise(len(d), band(120, 900, 3)) * np.exp(-d * 45)
    return fade(x, 0.002, 0.2)


def sweep():
    d = t(0.75)
    return fade(shaped_noise(len(d), band(1100, 6500, 3)) * np.sin(np.pi * np.minimum(d / 0.7, 1)) ** 1.6 * slow(len(d), 0.02, 0.5), 0.03, 0.08)


def write(name, x, peak, loop=False):
    x = x - np.mean(x)
    if loop:
        x = np.tanh(x / (4.5 * np.sqrt(np.mean(x ** 2)))) 
    x = x / np.max(np.abs(x)) * peak
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if loop:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3",
                        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", wav[:-4] + ".ogg"], check=True)
        os.remove(wav)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for f in (stream, wind, rain, crickets, fire):
        write(f.__name__, f(), 0.7, True)
    for i, f in enumerate((warbler, sparrow, tit, trill)):
        write("bird_%d" % (i + 1), f(), 0.6)
    for i in range(4):
        write("step_dirt_%d" % (i + 1), step_dirt(), 0.6)
        write("step_wood_%d" % (i + 1), step_wood(), 0.6)
    write("door", door(), 0.7)
    write("tap", tap(), 0.4)
    write("pickup", tune([587.3, 880.0], 0.09), 0.5)
    write("dish", tune([440.0, 587.3, 659.3, 880.0], 0.13), 0.55)
    write("sizzle", sizzle(), 0.5)
    write("shave", shave(), 0.45)
    write("page", page(), 0.35)
    write("plop", plop(), 0.5)
    write("splash", splash(), 0.55)
    write("thud", 0.8 * step_wood(), 0.4)
    # Ren's two tunes: one for the river, one for a full hall.
    write("shamisen", song(0.92, ["D+-A- B-A-", "G-E- D---", "a+-D- E-G-", "A--- ----", "A+-H- B-A-", "G-A- E---", "D+-E- D-b-", "a--- ----",
                                  "d+-a- D-E-", "G--A G-E-", "D+--- b-a-", "D--- ----"]), 0.6, True)
    write("shamisen_lively", song(0.5, ["D+-DA B-AG", "A+-GE D---", "D+-DA H-BA", "G+AGE D---", "A+-AB H-IH", "B+-AG A---", "G+-GE D-Eb", "a+bDE D---",
                                        "D+D-D A-A-", "B+A-G A---", "H+H-B A-G-", "E+G-E D---"]), 0.6, True)
    write("taiko", taiko(), 0.8)
    write("sweep", sweep(), 0.35)
