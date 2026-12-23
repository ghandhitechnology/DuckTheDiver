"""Makes the sounds for The Long Throat.

Run from the project folder:  python3 tools/make_pipe_audio.py
Needs numpy. The game adds the long echo itself, so these are mostly dry.
"""
import os
import wave

import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
SR = 32000
RNG = np.random.default_rng(5)

# The flock's song, in steps from A. The game plays single notes of it, one for every place.
SONG = [0, 5, 7, 8, 7, 3, 5]


def t(seconds):
    return np.arange(int(SR * seconds)) / SR


def env(x, attack, decay):
    return np.clip(x / attack, 0, 1) * np.exp(-np.maximum(0, x - attack) / decay)


def sweep(x, freq):
    """A sine whose pitch follows an array or a number."""
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(freq, x.shape)) / SR)


def band(n, low, high, rng=None, loop=False):
    """Noise with everything outside a range of pitches faded away. Loops if asked."""
    rng = rng or RNG
    f = np.fft.rfftfreq(n, 1 / SR)
    s = np.fft.rfft(rng.standard_normal(n))
    s *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    y = np.fft.irfft(s, n)
    return y / np.abs(y).max()


def save(name, y, peak=0.8, fade=True):
    y = y / np.abs(y).max() * peak
    if fade:
        k = min(len(y) // 2, int(SR * 0.012))
        y[-k:] *= np.linspace(1, 0, k)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((y * 32767).astype(np.int16).tobytes())


def wrap(y, seconds):
    """Folds whatever rings past the end back onto the start, so a loop has no seam."""
    n = int(SR * seconds)
    out = np.zeros(n)
    for i in range(0, len(y), n):
        part = y[i:i + n]
        out[:len(part)] += part
    return out


def space(y, seconds, dull, seed=1):
    """A long, dark echo, made by smearing the sound over fading noise."""
    x = t(seconds)
    tail = np.random.default_rng(seed).standard_normal(len(x)) * np.exp(-x / (seconds * 0.22)) * np.clip(x / 0.03, 0, 1)
    n = len(y) + len(tail)
    f = np.fft.rfftfreq(n, 1 / SR)
    z = np.fft.irfft(np.fft.rfft(y, n) * np.fft.rfft(tail, n) / (1 + (f / dull) ** 2), n)
    return z / np.abs(z).max()


def piano(semitone, seconds=4.0, soft=1.0):
    """A soft, felt-covered piano note."""
    x = t(seconds)
    f = 220.0 * 2 ** (semitone / 12)
    y = np.zeros(len(x))
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + 0.0004 * k * k)
        y += np.sin(2 * np.pi * fk * x + k) * np.exp(-x * (0.7 + 0.5 * k)) / k ** (1.3 + 0.5 * soft)
    thump = band(len(x), 60, 420) * np.exp(-x / 0.03) * 0.12
    return (y + thump) * np.clip(x / 0.006, 0, 1)


def place(out, y, at):
    i = int(at * SR)
    out[i:i + len(y)] += y[:max(0, len(out) - i)]


def hits():
    x = t(0.5)  # A drop landing: a pitch that jumps up as the bubble closes.
    f = 620 + 900 * np.clip((x - 0.018) / 0.05, 0, 1)
    save("drip", sweep(x, f) * (env(x, 0.001, 0.012) * 0.5 + env(np.maximum(0, x - 0.02), 0.002, 0.05)), 0.7)
    x = t(0.34)  # Little claws on wet stone.
    y = np.zeros(len(x))
    for k, at in enumerate(np.cumsum(RNG.uniform(0.018, 0.045, 9))):
        click = band(int(SR * 0.02), 1500, 7000) * env(t(0.02), 0.0006, 0.003)
        place(y, click * RNG.uniform(0.4, 1), at)
    save("skitter", y, 0.6)
    x = t(0.9)
    grit = np.sign(np.sin(2 * np.pi * np.cumsum(58 + 34 * np.sin(x * 4.0) + 12 * band(len(x), 2, 12)) / SR))
    save("creak", (grit * band(len(x), 300, 1700) * 0.7 + sweep(x, 170 + 60 * np.sin(x * 7)) * 0.3) * np.sin(np.pi * np.clip(x / 0.88, 0, 1)) ** 1.5, 0.6)
    x = t(0.55)
    save("hiss", band(len(x), 1800, 9000) * env(x, 0.03, 0.13) * (0.7 + 0.3 * np.sin(2 * np.pi * 43 * x))
         + sweep(x, 260 - 180 * x) * env(x, 0.02, 0.08) * 0.1, 0.6)
    x = t(0.34)
    save("squelch", (band(len(x), 180, 1500) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * (26 - 40 * x) * x))) * env(x, 0.006, 0.09)
                     + sweep(x, 210 - 330 * x) * env(x, 0.003, 0.06) * 0.8), 0.7)
    x = t(0.3)
    save("gulp", sweep(x, 130 + 260 * np.clip(x / 0.12, 0, 1) ** 2) * env(x, 0.02, 0.06) + band(len(x), 100, 500) * env(x, 0.01, 0.05) * 0.4, 0.7)
    x = t(0.5)  # Poison on feathers.
    save("sizzle", band(len(x), 2600, 10000) * env(x, 0.01, 0.13) * (0.6 + 0.4 * (band(len(x), 20, 70) > 0.05))
         + sweep(x, 520 - 420 * x) * env(x, 0.004, 0.07) * 0.5, 0.6)
    x = t(0.12)
    save("spark", band(len(x), 2500, 12000) * (band(len(x), 60, 260) > 0.12) * env(x, 0.001, 0.035), 0.6)
    x = t(3.2)  # Metal that remembers being bent.
    bend = 46 + 9 * np.sin(x * 1.7) + 5 * np.sin(x * 4.1)
    y = sum(sweep(x, bend * k * (1 + 0.013 * k)) * a for k, a in ((1, 0.8), (2, 0.8), (3, 0.9), (5, 0.7), (7, 0.55), (11, 0.35), (16, 0.2)))
    save("groan", space(y * np.sin(np.pi * np.clip(x / 3.1, 0, 1)) ** 2, 2.4, 700, 3), 0.8)
    note = piano(12, 3.4)
    x = t(3.4)
    bell = (np.sin(2 * np.pi * 440 * x) + 0.4 * np.sin(2 * np.pi * 1320.7 * x) * np.exp(-x * 3)) * env(x, 0.02, 0.8)
    y = np.concatenate([note * 0.8 + bell * 0.5, np.zeros(SR)])
    save("chime", y + 0.5 * space(y, 2.6, 2600, 4)[:len(y)], 0.6)
    x = t(4.6)  # The siren, from very far down the pipe.
    f = 330 + 210 * (0.5 - 0.5 * np.cos(2 * np.pi * np.clip(x / 2.3, 0, 2)))
    y = (sweep(x, f) + 0.5 * sweep(x, f * 1.008) + 0.4 * sweep(x, f * 2) + 0.25 * sweep(x, f * 3)) * np.clip(x / 0.5, 0, 1) * np.clip((4.6 - x) / 0.7, 0, 1)
    far = space(y, 3.0, 900, 6)
    save("siren", far * 0.9 + 0.25 * np.pad(y, (0, len(far) - len(y))), 0.8)
    x = t(6.0)  # The wave.
    roar = band(len(x), 40, 380) * 1.2 + band(len(x), 300, 3200) * 0.6
    save("wave", roar * np.clip(x / 0.5, 0, 1) ** 1.5 * np.clip((6.0 - x) / 3.2, 0, 1), 0.85)


def loops():
    n = int(SR * 16)
    x = np.arange(n) / SR
    beat = 2 * np.pi * x / 16  # Whole turns every 16 seconds, so everything meets itself again.
    low = 41.25
    y = np.sin(2 * np.pi * low * x) * (0.8 + 0.2 * np.sin(beat * 3))
    y += 0.55 * np.sin(2 * np.pi * (low * 1.5 + 0.0625) * x + 0.6 * np.sin(beat * 2)) * (0.6 + 0.4 * np.sin(beat + 1))
    y += 0.3 * np.sin(2 * np.pi * (low * 2 + 0.125) * x) * (0.5 + 0.5 * np.sin(beat * 2 + 2))
    # Small speakers can't play any of that, so the same chord sits higher up too, coming and going.
    for k, (ratio, loud) in enumerate(((3, 0.42), (4, 0.34), (4.5, 0.2), (6, 0.2), (7.125, 0.1), (9, 0.09))):
        f = round(low * ratio * 16) / 16
        swell = (0.5 + 0.5 * np.sin(beat * (1 + k % 3) + k * 1.9)) ** 1.6
        y += loud * swell * (np.sin(2 * np.pi * f * x) + 0.8 * np.sin(2 * np.pi * (f + 0.1875) * x + k))
    y += 0.09 * np.sin(2 * np.pi * low * 4.75 * x + 2 * np.sin(beat)) * np.clip(np.sin(beat * 1 + 4), 0, 1) ** 2
    breath = band(n, 90, 480) * (0.5 + 0.5 * np.sin(beat * 2 - 1)) ** 2 * 0.8
    air = band(n, 500, 1600) * (0.5 + 0.5 * np.sin(beat * 3 + 2)) ** 3 * 0.2
    save("pipe_drone", y * 0.5 + breath + air, 0.55, fade=False)

    n = int(SR * 4)
    save("pour", band(n, 250, 2600) * 0.7 + band(n, 1800, 7000) * 0.35 + band(n, 60, 260) * 0.5, 0.5, fade=False)

    # Under the swamp: the first notes of the song on a slow piano, through a lot of stone.
    y = np.zeros(int(SR * 24))
    for i, (k, at, loud) in enumerate(((SONG[0], 0.2, 1), (SONG[1], 2.0, 0.8), (SONG[2], 3.8, 0.9), (SONG[1], 7.4, 0.6),
                                       (SONG[0], 9.2, 0.8), (-5, 11.0, 0.55), (SONG[2], 14.6, 0.7), (SONG[3], 16.4, 0.8), (SONG[1], 18.2, 0.6))):
        place(y, piano(k, 5) * loud, at)
        if i % 3 == 0:
            place(y, piano(k - 24, 6, 1.6) * 0.8, at)
    wet = space(y, 3.4, 1300, 8)
    save("above_mud", wrap(np.pad(y, (0, len(wet) - len(y))) * 0.45 + wet, 24), 0.5, fade=False)

    # The same song without the stone, for the title screen. It breaks off before its last note.
    y = np.zeros(int(SR * 36))
    for i, (k, at, loud) in enumerate(((SONG[0], 0.4, 0.8), (SONG[1], 2.6, 0.7), (SONG[2], 4.8, 0.85), (SONG[1], 9.2, 0.5), (SONG[0], 11.4, 0.7), (-5, 13.6, 0.5),
                                       (SONG[2], 18.0, 0.7), (SONG[3], 20.2, 0.85), (SONG[1], 22.4, 0.6), (SONG[2], 26.8, 0.6), (SONG[3], 29.0, 0.5))):
        place(y, piano(k, 6) * loud, at)
        if i % 3 == 0:
            place(y, piano(k - 24, 7, 1.6) * 0.7, at)
            place(y, piano(k - 12, 6, 1.4) * 0.3, at + 1.1)
    wet = space(y, 2.8, 2600, 12)
    save("title_theme", wrap(np.pad(y, (0, len(wet) - len(y))) * 0.75 + wet * 0.7, 36), 0.55, fade=False)

    # Under the waste plant: pumps, slow as a heartbeat.
    y = np.zeros(int(SR * 6.4))
    x = t(0.9)
    thud = sweep(x, 74 * np.exp(-x * 5) + 36) * env(x, 0.012, 0.16) + band(len(x), 50, 240) * env(x, 0.02, 0.11) * 0.5
    x = t(1.3)
    hush = band(len(x), 400, 2400) * np.sin(np.pi * np.clip(x / 1.25, 0, 1)) ** 2 * 0.13
    for k in range(4):
        place(y, thud, k * 1.6 + 0.05)
        place(y, thud * 0.62, k * 1.6 + 0.4)
        place(y, hush, k * 1.6 + 0.62)
    wet = space(y, 1.8, 600, 9)
    save("above_belly", wrap(np.pad(y, (0, len(wet) - len(y))) + wet * 0.8, 6.4), 0.6, fade=False)

    # The end of the pipe: waves, gulls that might be the flock, and nearly all of the song.
    n = int(SR * 28)
    x = np.arange(n) / SR
    swell = (0.5 + 0.5 * np.sin(2 * np.pi * x / 7 - 1.2)) ** 2
    y = band(n, 180, 1500) * swell * 0.5 + band(n, 1200, 6000) * swell ** 2 * 0.24 + band(n, 40, 200) * 0.2
    calls = np.zeros(n)
    for i, k in enumerate(SONG):
        c = t(1.9)
        f = 440 * 2 ** (k / 12) * (1 + 0.018 * np.sin(2 * np.pi * 5.2 * c) * np.clip(c / 0.6, 0, 1)) * (1 - 0.06 * np.exp(-c * 14))
        note = (sweep(c, f) + 0.35 * sweep(c, f * 2) + 0.12 * sweep(c, f * 3)) * np.sin(np.pi * np.clip(c / 1.85, 0, 1)) ** 0.7
        place(calls, note * (0.75 + 0.25 * (i % 2)), 3.0 + i * 2.1)
        place(calls, piano(k, 5) * 0.8, 3.0 + i * 2.1)
    wet = space(calls, 4.0, 1800, 11)
    save("above_sea", wrap(wet * 0.62, 28) + y * 0.8, 0.6, fade=False)

    n = int(SR * 8)  # The factory: close enough to feel.
    x = np.arange(n) / SR
    y = sum(np.sin(2 * np.pi * f * x + i) * a for i, (f, a) in enumerate(((50, 1), (100, 0.6), (150, 0.35), (200.125, 0.45), (300, 0.35), (450.125, 0.16))))
    knock = np.zeros(n)
    for k in range(16):
        place(knock, band(int(SR * 0.2), 90, 700, np.random.default_rng(k)) * env(t(0.2), 0.002, 0.03) * (1 if k % 4 == 0 else 0.45), k * 0.5)
    save("factory_hum", y * 0.5 + knock * 0.5, 0.5, fade=False)


if __name__ == "__main__":
    hits()
    loops()
    print("Wrote the pipe sounds")
