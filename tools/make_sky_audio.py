"""Makes the sounds of the weather over Empty Windows.

Run from the project folder:  python3 tools/make_sky_audio.py
Needs numpy. sky_rain and sky_wind are loops.
"""
import numpy as np

from make_pipe_audio import SR, band, env, place, save, space, t, wrap

RNG = np.random.default_rng(41)


def slow(n, waves, seed):
    """A swell between 0 and 1 that ends exactly where it began."""
    x = np.arange(n) / n
    r = np.random.default_rng(seed)
    y = sum(np.sin(2 * np.pi * (k * x + r.random())) / k ** 0.5 for k in waves)
    return (y - y.min()) / (y.max() - y.min())


def rain():
    """Heavy rain on a whole city: a wide hush, and single drops on tin, leaves and stone nearby."""
    long = 7.0
    n = int(SR * long)
    y = band(n, 900, 7000, RNG, True) * 0.42 * (0.82 + 0.18 * slow(n, (2, 3, 5), 1))
    y += band(n, 160, 900, RNG, True) * 0.3 * (0.75 + 0.25 * slow(n, (1, 4), 2))
    y += band(n, 40, 160, RNG, True) * 0.2
    drops = np.zeros(int(SR * (long + 0.3)))
    for _ in range(620):
        x = t(0.05)
        f = RNG.choice([1100, 1700, 2600, 3900]) * RNG.uniform(0.8, 1.25)
        tick = np.sin(2 * np.pi * f * x) * np.exp(-x / RNG.uniform(0.003, 0.012))
        tick += band(len(x), 1500, 8000, RNG) * np.exp(-x / 0.004) * 0.7
        place(drops, tick * RNG.random() ** 2.5 * 0.5, RNG.random() * long)
    save("sky_rain", y + wrap(drops, long), 0.62, False)


def wind():
    """Wind above the roofs. Nothing up there to stop it, so it sings a little."""
    long = 9.0
    n = int(SR * long)
    x = np.arange(n) / SR
    gust = slow(n, (1, 2, 3, 5), 7)
    y = band(n, 90, 420, RNG, True) * (0.35 + 0.65 * gust)
    y += band(n, 400, 1500, RNG, True) * 0.4 * gust ** 2
    y += band(n, 1500, 5000, RNG, True) * 0.1 * gust ** 3
    for f, a in ((392.0, 0.05), (523.25, 0.03)):  # Whole turns only, so the end meets the start.
        f = round(f * long) / long
        y += np.sin(2 * np.pi * f * x + 5.0 * slow(n, (1, 3), 9)) * a * slow(n, (2, 3), 11) ** 2
    save("sky_wind", y, 0.6, False)


def thunder():
    """Far away, behind the plant. No crack, only the sky moving furniture."""
    x = t(6.5)
    y = np.zeros(len(x))
    for _ in range(16):
        at = RNG.random() ** 1.5 * 3.4
        z = t(2.4)
        roll = band(len(z), 28, RNG.uniform(90, 190), RNG) * env(z, RNG.uniform(0.05, 0.3), RNG.uniform(0.35, 0.9))
        place(y, roll * RNG.uniform(0.3, 1.0) * np.exp(-at * 0.35), at)
    y = np.tanh(y * 1.4)
    wide = space(y, 3.0, 260, 5)[:len(y)]
    y = y / np.abs(y).max() * 0.7 + wide * 0.6
    save("sky_thunder", y * np.clip((6.5 - x) / 1.5, 0, 1) * np.clip(x / 0.08, 0, 1), 0.8)


def flock():
    """Fifty birds leave a roof at once."""
    y = np.zeros(int(SR * 3.2))
    for _ in range(50):
        at, rate = RNG.random() ** 1.6 * 0.7, RNG.uniform(9, 13)
        loud = RNG.uniform(0.3, 1.0)
        for k in range(int(rate * 2.0)):
            z = t(0.055)
            beat = band(len(z), 350, 2400, RNG) * np.sin(np.pi * np.clip(z / 0.05, 0, 1)) ** 2
            place(y, beat * loud * np.exp(-k / rate / 0.75), at + (k + RNG.uniform(-0.1, 0.1)) / rate + 0.02)
    y = y / np.abs(y).max()
    save("sky_flock", y + space(y, 1.2, 1400, 8)[:len(y)] * 0.4, 0.75)


if __name__ == "__main__":
    for make in (rain, wind, thunder, flock):
        make()
    print("Wrote the sounds of the sky")
