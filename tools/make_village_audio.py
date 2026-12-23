"""Makes the sounds for the drowned village and the watchtower.

Run from the project folder:  python3 tools/make_village_audio.py
Needs numpy. Both places are outdoors, so these are dry. Everything with a pitch is tuned to D, F or A,
because the village's music (music/drowned.ogg) is in D minor.
"""
import numpy as np

from make_pipe_audio import SR, band, env, place, save, space, sweep, t, wrap

R = np.random.default_rng(31)
D5, A4 = 587.33, 440.0


def ring_out(x, f, parts):
    """A struck bell. parts: how high, how loud and how long every partial is."""
    return sum(np.sin(2 * np.pi * f * k * x + k) * a * np.exp(-x / d) for k, a, d in parts)


# Hum, prime, tierce (the minor third that makes a bell sound like a bell), quint, nominal and up.
BELL = ((0.5, 0.5, 2.6), (1.0, 1.0, 1.7), (1.189, 0.6, 1.3), (1.498, 0.35, 0.9), (2.0, 0.8, 1.0), (2.51, 0.3, 0.5), (3.01, 0.25, 0.35), (4.02, 0.18, 0.2), (5.4, 0.1, 0.1))


def bells():
    x = t(3.2)
    y = ring_out(x, D5, BELL) * np.clip(x / 0.0015, 0, 1)
    y += 0.5 * ring_out(x, D5 * 1.0025, BELL)  # It beats against itself a little. It is old.
    y += band(len(x), 2000, 8000, R) * np.exp(-x / 0.006) * 0.7
    save("village_bell", y, 0.62)
    # The great one, from under the water: no attack, no brightness, and the pitch swims.
    x = t(8.5)
    f = D5 / 4 * (1 + 0.0035 * np.sin(2 * np.pi * 0.43 * x) + 0.002 * np.sin(2 * np.pi * 1.1 * x + 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.zeros(len(x))
    for k, a, d in ((0.5, 0.75, 4.2), (1.0, 1.0, 3.2), (1.189, 0.75, 2.6), (1.498, 0.4, 1.8), (2.0, 0.55, 1.7), (2.51, 0.14, 0.9), (3.01, 0.1, 0.6)):
        y += np.sin(ph * k + k) * a * np.exp(-x / d)
    y *= np.clip(x / 0.06, 0, 1) * (0.84 + 0.16 * np.sin(2 * np.pi * 0.7 * x + 2))
    y = y * 0.8
    bub = np.zeros(len(x))
    for _ in range(26):
        n = t(0.07)
        g = R.uniform(260, 700)
        place(bub, np.sin(2 * np.pi * (g + 900 * n) * n) * env(n, 0.004, 0.016) * R.uniform(0.02, 0.09), R.uniform(0.1, 4.5))
    far = space(y, 4.0, 420, 8)
    y = np.pad(y, (0, len(far) - len(y))) * 0.7 + far * 1.1
    y[:len(bub)] += bub
    k = int(SR * 9.5)
    y = y[:k] * np.clip((k - np.arange(k)) / (SR * 1.6), 0, 1)
    save("village_deep_bell", y, 0.72)


def water():
    x = t(1.1)
    y = band(len(x), 120, 900, R) * (np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 2 + 0.6 * np.sin(np.pi * np.clip((x - 0.42) / 0.6, 0, 1)) ** 2)
    for _ in range(7):
        n = t(0.05)
        g = R.uniform(420, 1100)
        place(y, np.sin(2 * np.pi * (g + 2400 * n) * n) * env(n, 0.002, 0.01) * R.uniform(0.1, 0.35), R.uniform(0.05, 0.9))
    save("village_lap", y, 0.5)
    sec = 4.0  # Water running along a hull.
    n = int(SR * sec)
    x = np.arange(n) / SR
    y = band(n, 260, 1900, R) * (0.75 + 0.25 * np.sin(2 * np.pi * x * 5 / sec) * np.sin(2 * np.pi * x * 3 / sec + 1)) + band(n, 60, 260, R) * 0.6
    drops = np.zeros(n + SR)
    for _ in range(90):
        q = t(0.03)
        place(drops, np.sin(2 * np.pi * (R.uniform(600, 1700) + 3000 * q) * q) * env(q, 0.001, 0.006) * R.uniform(0.05, 0.3), R.uniform(0, sec))
    save("village_wake", y + wrap(drops, sec), 0.6, fade=False)
    x = t(0.5)  # A hull against a pole, with the hollow of the boat behind it.
    y = sum(np.sin(2 * np.pi * f * x) * np.exp(-x / d) * a for f, d, a in ((92, 0.11, 1), (147, 0.08, 0.7), (233, 0.05, 0.4), (391, 0.02, 0.3)))
    save("village_knock", y + band(len(x), 200, 1800, R) * np.exp(-x / 0.012) * 0.7, 0.7)


def wind():
    x = t(6.6)
    swell = np.clip(x / 0.9, 0, 1) ** 1.6 * np.clip((6.6 - x) / 2.6, 0, 1) ** 1.3 * (0.82 + 0.18 * np.sin(x * 2.3))
    y = band(len(x), 70, 520, R) + band(len(x), 500, 1600, R) * 0.4 * (0.5 + 0.5 * np.sin(x * 1.7 + 1))
    wire = sum(sweep(x, A4 / 2 * k * (1 + 0.004 * np.sin(x * 2.1 * k))) * a for k, a in ((1, 0.05), (2, 0.045), (3, 0.03), (4, 0.014)))  # The wires hum in it.
    save("village_gust", (y + wire * np.clip(x / 1.6, 0, 1)) * swell, 0.6)


def wood():
    x = t(0.55)  # A rusty spindle.
    f = 1180 + 260 * np.sin(x * 11) + 40 * np.sin(2 * np.pi * 37 * x)
    save("village_cock", (sweep(x, f) + 0.5 * sweep(x, f * 2.02) + 0.3 * sweep(x, f * 3.1)) * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 1.6 * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 61 * x))), 0.4)
    x = t(1.25)  # Shingles on their way down.
    y = band(len(x), 300, 3400, R) * 0.35 * np.clip(x / 0.1, 0, 1) * np.clip((1.25 - x) / 0.3, 0, 1)
    at = 0.0
    while at < 1.1:
        q = t(0.05)
        f = R.uniform(320, 900)
        place(y, (np.sin(2 * np.pi * f * q) + 0.5 * np.sin(2 * np.pi * f * 2.3 * q)) * np.exp(-q / 0.008) * R.uniform(0.4, 1), at)
        at += R.uniform(0.018, 0.07) * (1.5 - at * 0.7)
    save("village_slide", y, 0.6)
    x = t(0.5)
    y = np.zeros(len(x))
    for at, a in ((0.0, 1), (0.05, 0.5), (0.13, 0.8), (0.2, 0.35), (0.31, 0.5)):
        q = t(0.12)
        place(y, (band(len(q), 500, 5000, R) * np.exp(-q / 0.008) + np.sin(2 * np.pi * R.uniform(180, 320) * q) * np.exp(-q / 0.02)) * a, at)
    save("village_crack", y, 0.65)
    x = t(1.3)
    y = band(len(x), 60, 700, R) * np.exp(-x / 0.16) + band(len(x), 700, 4000, R) * np.exp(-x / 0.05) * 0.7
    for _ in range(22):
        q = t(0.1)
        f = R.uniform(150, 700)
        place(y, np.sin(2 * np.pi * f * q) * np.exp(-q / 0.018) * R.uniform(0.15, 0.6), abs(R.normal(0, 0.28)))
    save("village_break", y, 0.75)
    for name, low, seconds, loud in (("village_sweep", 41, 1.3, 0.55), ("village_rock", 74, 0.62, 0.42)):  # Dry wood on wood.
        x = t(seconds)
        rate = low + low * 0.45 * np.sin(np.pi * x / seconds) + 6 * band(len(x), 2, 9, R)
        tick = np.maximum(0, np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** 24
        body = sum(np.sin(2 * np.pi * f * x) for f in (low * 5.1, low * 8.3, low * 13.7))
        save(name, (tick * (body * 0.25 + band(len(x), 300, 2600, R))) * np.sin(np.pi * np.clip(x / seconds, 0, 1)) ** 0.8, loud)


def stare():
    """You are being looked at: a low D and F that hold their breath."""
    x = t(3.4)
    y = sum(sweep(x, f * (1 + 0.002 * np.sin(x * 3 + f))) * a for f, a in ((73.42, 1.0), (146.83, 0.5), (174.61, 0.32), (220.0, 0.12)))
    y = y * np.clip(x / 1.2, 0, 1) ** 2 * np.clip((3.4 - x) / 1.8, 0, 1) ** 1.5 + band(len(x), 200, 900, R) * 0.05 * np.sin(np.pi * x / 3.4) ** 2
    save("village_stare", y, 0.55)


def tower():
    sec = 3.0  # A pulley that turns: iron, rope, and one bad tooth.
    n = int(SR * sec)
    x = np.arange(n) / SR
    y = band(n, 200, 1400, R) * 0.22
    extra = np.zeros(n + SR)
    for i in range(12):
        q = t(0.12)
        f = 620 if i % 4 else 430
        place(extra, (np.sin(2 * np.pi * f * q) + 0.6 * np.sin(2 * np.pi * f * 2.76 * q)) * np.exp(-q / 0.02) * (0.5 if i % 4 else 1.0), i * sec / 12)
    f = 300 + 60 * np.sin(2 * np.pi * x * 4 / sec)
    squeal = np.sin(2 * np.pi * (300 * x - 60 * sec / 4 / (2 * np.pi) * np.cos(2 * np.pi * x * 4 / sec))) * np.maximum(0, np.sin(2 * np.pi * x * 2 / sec)) ** 3 * 0.12
    save("tower_hoist", y + wrap(extra, sec) + squeal, 0.55, fade=False)
    x = t(0.4)
    save("tower_latch", sum(np.sin(2 * np.pi * f_ * x) * np.exp(-x / d) * a for f_, d, a in ((410, 0.06, 1), (1130, 0.04, 0.7), (2350, 0.02, 0.5))) + band(len(x), 900, 6000, R) * np.exp(-x / 0.005), 0.65)
    x = t(2.6)  # A barrel that empties itself.
    y = band(len(x), 150, 2600, R) * np.clip(x / 0.12, 0, 1) * np.exp(-np.maximum(0, x - 0.8) / 0.5) + band(len(x), 60, 300, R) * np.exp(-x / 0.7) * 0.6
    save("tower_pour", y, 0.6)
    sec = 12.0  # Wind through iron, high up. It whistles on D and A.
    n = int(SR * sec)
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    y = band(n, 60, 480, R) * (0.6 + 0.25 * np.sin(turn * 2) + 0.15 * np.sin(turn * 5 + 1)) + band(n, 500, 1800, R) * 0.28 * (0.5 + 0.5 * np.sin(turn * 3 + 2)) ** 2
    for f_, a, k in ((293.66, 0.05, 2), (440.0, 0.04, 3), (587.33, 0.02, 5)):
        whole = round(f_ * sec) / sec
        y += np.sin(2 * np.pi * whole * x + 0.8 * np.sin(turn * 7)) * a * (0.5 + 0.5 * np.sin(turn * k + k)) ** 3
    save("tower_wind", y, 0.55, fade=False)
    x = t(0.5)
    save("tower_flag", band(len(x), 100, 1500, R) * (env(x, 0.012, 0.05) + 0.7 * env(np.maximum(0, x - 0.17), 0.012, 0.05) * (x > 0.17) + 0.4 * env(np.maximum(0, x - 0.33), 0.012, 0.04) * (x > 0.33)), 0.5)
    x = t(0.05)  # The counter: a dry little click.
    save("tower_click", band(len(x), 1800, 9000, R) * np.exp(-x / 0.0022) + np.sin(2 * np.pi * 2400 * x) * np.exp(-x / 0.004) * 0.4, 0.5)


def flock():
    """Forty-one ducks, very far away. Four notes of their song reach you: A D E F."""
    y = np.zeros(int(SR * 11))
    for note, at in ((0, 0.6), (5, 1.9), (7, 3.2), (8, 4.6)):
        for _ in range(9):
            long_ = R.uniform(0.7, 1.2) * (1.8 if note == 8 else 1.0)
            x = t(long_)
            f = A4 * 2 ** ((note + R.normal(0, 0.09)) / 12) * (1 + 0.012 * np.exp(-x * 9) + 0.004 * np.sin(2 * np.pi * R.uniform(4.5, 6.5) * x))
            voice = sum(sweep(x, f * k) * a for k, a in ((1, 1), (2, 0.42), (3, 0.24), (4, 0.09)))
            place(y, voice * np.sin(np.pi * np.clip(x / long_, 0, 1)) ** 0.8 * R.uniform(0.4, 1), at + abs(R.normal(0, 0.16)))
    for _ in range(26):  # And single calls in between.
        x = t(0.16)
        f = R.uniform(480, 640) * (1 - 0.6 * x)
        place(y, (sweep(x, f) + 0.6 * sweep(x, f * 2) + 0.4 * sweep(x, f * 3)) * np.sin(np.pi * x / 0.16) * R.uniform(0.05, 0.2), R.uniform(0.2, 7.5))
    wet = space(y, 4.5, 1300, 14)
    y = np.pad(y * 0.16, (0, len(wet) - len(y))) + wet
    k = int(SR * 11.5)
    save("tower_flock", y[:k] * np.clip((k - np.arange(k)) / (SR * 3.0), 0, 1), 0.6)


if __name__ == "__main__":
    for step in (bells, water, wind, wood, stare, tower, flock):
        step()
    print("Wrote the sounds of the village and the tower")
