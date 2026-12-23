"""Makes the sounds for the stairwell of Empty Windows.

Run from the project folder:  python3 tools/make_stairs_audio.py
Needs numpy. The game adds the echo itself, so these are mostly dry.
"""
import numpy as np

from make_pipe_audio import SR, band, env, piano, save, sweep, t


def ring(x, tones):
    """Something hard that has been hit: (pitch, how long it rings, how loud)."""
    return sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.0006, d) * a for f, d, a in tones)


def late(y, seconds, long):
    out = np.zeros(int(SR * long))
    i = int(seconds * SR)
    out[i:i + len(y)] += y[:len(out) - i]
    return out


def hop():
    x = t(0.09)  # Two small feet on stone.
    save("stairs_hop", band(len(x), 300, 2600) * env(x, 0.001, 0.012) + sweep(x, 420 * np.exp(-x * 18) + 160) * env(x, 0.001, 0.018) * 0.6, 0.45)


def bolt():
    """Rust lets go, the bolt runs back, and the whole hall hears it stop."""
    long = 2.1
    x = t(0.42)
    grind = band(len(x), 500, 3600) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(26 + 90 * x / 0.42) / SR))) * np.clip(x / 0.05, 0, 1) * (0.35 + x)
    grind += sweep(x, 760 + 500 * x + 60 * np.sin(2 * np.pi * 31 * x)) * 0.25 * np.clip(x / 0.1, 0, 1)
    y = late(grind * 0.55, 0.0, long)
    x = t(1.6)
    stop = ring(x, ((146, 0.42, 1), (233, 0.3, 0.8), (391, 0.24, 0.7), (612, 0.17, 0.6), (987, 0.12, 0.45), (1710, 0.07, 0.35), (2890, 0.04, 0.25)))
    stop += sweep(x, 70 * np.exp(-x * 9) + 44) * env(x, 0.002, 0.16) * 1.6 + band(len(x), 200, 5000) * env(x, 0.0008, 0.02) * 1.4
    y += late(stop, 0.4, long)
    x = t(0.5)
    y += late(ring(x, ((310, 0.1, 0.6), (820, 0.07, 0.5), (1510, 0.05, 0.3))), 0.56, long) * 0.5
    save("stairs_bolt", y, 0.85)


def cabin():
    """The lift takes the weight: a thump, a cable that sings, and a long groan."""
    x = t(2.4)
    y = sweep(x, 58 * np.exp(-x * 5) + 38) * env(x, 0.004, 0.2) * 1.5 + band(len(x), 90, 1200) * env(x, 0.001, 0.05) * 0.9
    f = 93 + 14 * np.sin(2 * np.pi * 1.25 * x) * np.exp(-x * 1.1) + 5 * np.sin(2 * np.pi * 5.3 * x)
    rub = 0.45 + 0.55 * np.abs(np.sin(2 * np.pi * np.cumsum(19 + 9 * np.sin(2 * np.pi * 1.25 * x)) / SR))
    groan = sum(sweep(x, f * k) / k ** 0.8 for k in (1, 2, 3, 5, 7)) * rub * np.clip((x - 0.05) / 0.2, 0, 1) * np.exp(-x / 0.62)
    twang = sweep(x, 212 + 30 * np.exp(-x * 6) + 5 * np.sin(2 * np.pi * 7 * x)) * env(x, 0.003, 0.4) + sweep(x, 531 + 60 * np.exp(-x * 6)) * env(x, 0.003, 0.22) * 0.4
    save("stairs_cabin", y + groan * 0.4 + twang * 0.42, 0.75)


def china():
    rng = np.random.default_rng(8)
    long = 0.5
    y = np.zeros(int(SR * long))
    for i in range(7):
        x = t(0.2)
        f = rng.uniform(2100, 4300)
        y += late(ring(x, ((f, 0.03, 1), (f * 1.53, 0.022, 0.6), (f * 2.41, 0.012, 0.4))) * rng.uniform(0.3, 1) * 0.86 ** i, i * rng.uniform(0.026, 0.05), long)
    save("stairs_plates", y, 0.55)
    long = 0.9
    x = t(0.12)
    y = late(band(len(x), 1800, 9000) * env(x, 0.0005, 0.018), 0, long) * 1.3
    for i in range(16):
        x = t(0.24)
        f = rng.uniform(2600, 7000)
        y += late(ring(x, ((f, 0.04, 1), (f * 1.37, 0.03, 0.6))) * rng.uniform(0.2, 0.8) * 0.9 ** i, 0.01 + rng.random() ** 2 * 0.5, long)
    save("stairs_smash", y, 0.62)


def paper():
    x = t(0.6)
    beat = np.abs(np.sin(2 * np.pi * np.cumsum(17 - 11 * x) / SR)) ** 3
    save("stairs_letters", band(len(x), 1300, 7000) * beat * np.exp(-x / 0.22) * np.clip(x / 0.01, 0, 1), 0.42)


def lamp():
    x = t(0.7)  # A hook that has not moved for thirty years.
    f = 880 + 260 * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) + 30 * np.sin(2 * np.pi * 43 * x)
    save("stairs_lamp", (sweep(x, f) + 0.5 * sweep(x, f * 2.02) + 0.25 * sweep(x, f * 3.05)) * np.sin(np.pi * np.clip(x / 0.6, 0, 1)) ** 1.6 * (0.7 + 0.3 * np.sin(2 * np.pi * 43 * x))
         + band(len(x), 1500, 5000) * 0.05 * np.sin(np.pi * np.clip(x / 0.6, 0, 1)), 0.4)


def key():
    """One key of an old piano. The game plays it at every pitch it needs. This is an A."""
    y = piano(0, 2.6, 0.75)
    x = t(2.6)
    y = y + 0.4 * np.sin(2 * np.pi * 220 * 1.007 * x) * np.exp(-x * 1.5) + band(len(x), 80, 900) * env(x, 0.001, 0.02) * 0.4
    save("stairs_key", y * np.clip((2.6 - x) / 0.5, 0, 1), 0.6)


def chute():
    x = t(1.5)  # A small duck in a tin pipe.
    y = band(len(x), 240, 2100) * (0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(9 + 12 * x) / SR)) * np.clip(x / 0.25, 0, 1) * np.clip((1.5 - x) / 0.5, 0, 1)
    y += (sweep(x, 173) + 0.6 * sweep(x, 291) + 0.4 * sweep(x, 437)) * 0.12 * np.clip(x / 0.1, 0, 1) * np.exp(-x / 0.8)
    save("stairs_chute", y, 0.5)


def air():
    """A tall empty house, breathing. Low, with a hollow note in it, and now and then a draught."""
    sec = 20
    n = SR * sec
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    rng = np.random.default_rng(12)
    y = band(n, 45, 260, rng) * (0.62 + 0.24 * np.sin(turn * 2) + 0.14 * np.sin(turn * 5 + 1.3))
    y += band(n, 280, 760, rng) * (0.5 + 0.5 * np.sin(turn * 3 + 2)) ** 3 * 0.24
    for f, k, ph, a in ((110, 1, 0.4, 0.1), (165, 2, 2.2, 0.06), (331, 3, 4.1, 0.03)):
        f = round(f * sec) / sec
        y += np.sin(2 * np.pi * f * x + 1.5 * np.sin(turn * 4 + ph)) * (0.5 + 0.5 * np.sin(turn * k + ph)) ** 3 * a
    save("stairs_air", y, 0.5, fade=False)


if __name__ == "__main__":
    for step in (hop, bolt, cabin, china, paper, lamp, key, chute, air):
        step()
    print("Wrote the stairwell's sounds")
