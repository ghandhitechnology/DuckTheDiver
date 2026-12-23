"""Makes the sounds for the radio flat, for pulling things and for growing up.

Run from the project folder:  python3 tools/make_flat_audio.py
Needs numpy.
"""
import numpy as np

from make_city_audio import HOWL, LINE, CHORDS, RADIO
from make_pipe_audio import SR, SONG, band, env, piano, place, save, space, sweep, t


def tug():
    x = t(0.2)  # A very small duck, trying very hard.
    u = x / 0.2
    f = 330 + 120 * np.sin(np.pi * np.clip(u * 1.2, 0, 1)) - 70 * u + 9 * np.sin(2 * np.pi * 41 * x)
    y = sum(sweep(x, f * k) / k ** 0.8 * (1 + 1.6 * np.exp(-((f * k - 1500) / 420) ** 2)) for k in range(1, 9))
    y = np.tanh(y * 0.6) * (0.72 + 0.28 * np.sin(2 * np.pi * 58 * x)) + band(len(x), 900, 3200) * 0.16
    save("tug_grunt", y * np.sin(np.pi * np.clip(u, 0, 1)) ** 0.6, 0.5)

    x = t(0.75)  # It gives way: a crack, a thump, and iron that keeps on ringing.
    y = band(len(x), 700, 9000) * env(x, 0.0006, 0.012) * 1.5
    y += sweep(x, 150 * np.exp(-x * 9) + 52) * env(x, 0.002, 0.09) * 1.1
    for f, d, a in ((640, 0.16, 0.34), (1015, 0.12, 0.26), (1730, 0.08, 0.2), (2890, 0.05, 0.12)):
        y += np.sin(2 * np.pi * f * x + f) * env(x, 0.001, d) * a
    for k, at in enumerate((0.09, 0.15, 0.24, 0.36)):
        place(y, band(int(SR * 0.05), 1300, 6000) * env(t(0.05), 0.0008, 0.008) * 0.34 / (1 + k * 0.6), at)
    save("tug_snap", y, 0.75)

    x = t(0.09)  # One tooth of a ratchet.
    save("tug_click", band(len(x), 900, 5200) * env(x, 0.0006, 0.006) + np.sin(2 * np.pi * 1180 * x) * env(x, 0.0006, 0.016) * 0.5
         + np.sin(2 * np.pi * 310 * x) * env(x, 0.001, 0.02) * 0.5, 0.5)


def growing():
    y = np.zeros(int(SR * 4.2))
    x = t(1.1)  # Feathers letting go, all at once.
    place(y, band(len(x), 500, 6500) * np.clip(x / 0.03, 0, 1) * np.exp(-x / 0.24) * 0.5, 0.0)
    for i, k in enumerate((SONG[0], SONG[1], SONG[2], 12, 17)):  # The flock's song, climbing.
        place(y, piano(k, 3.2, 1.1) * (0.6 + 0.1 * i), 0.05 + i * 0.13)
    place(y, piano(-12, 3.4, 1.6) * 0.9, 0.05)
    save("grow_up", y + 0.6 * space(y, 2.4, 2400, 31)[:len(y)], 0.62)


def lullaby():
    """The radio's waltz and the dog's answer, slow and quiet. The first time both halves are one song."""
    beat = 0.56
    y = np.zeros(int(SR * (beat * 3 * 8 + 5)))

    def at(bar, b):
        return ((bar - 1) * 3 + b) * beat + 0.1
    for bar, b, long, half in RADIO:
        if bar <= 8:
            place(y, piano(half, 1.4 + long * 0.9, 1.5) * 0.8, at(bar, b))
    for bar, b, long, a, to in HOWL:
        if bar <= 8:  # He sings it in his sleep.
            x = t(long * beat + 0.5)
            u = x / x[-1]
            f = 220.0 * 2 ** ((a + (to - a) * np.clip((u - 0.1) / 0.3, 0, 1)) / 12)
            hum = (sweep(x, f) + 0.3 * sweep(x, f * 2) + 0.08 * sweep(x, f * 3)) * np.sin(np.pi * u) ** 0.8
            place(y, hum * 0.34, at(bar, b))
            place(y, piano(to, 3.0, 1.5) * 0.55, at(bar, b) + beat * 0.7)
    for i, name in enumerate(LINE[:8]):
        root, *rest = CHORDS[name]
        place(y, piano(root - 12, 2.4, 1.9) * 0.55, at(i + 1, 0))
        for b, half in zip((1, 2), rest):
            place(y, piano(half, 1.6, 1.9) * 0.24, at(i + 1, b))
    place(y, piano(-12, 5, 1.8) * 0.7, at(9, 0))
    place(y, piano(0, 5, 1.6) * 0.5, at(9, 0) + 0.06)
    wet = space(y, 2.8, 1900, 33)[:len(y)]
    y = y * 0.62 + wet * 0.5
    y *= np.clip(np.arange(len(y)) / SR / 0.05, 0, 1) * np.clip((len(y) / SR - np.arange(len(y)) / SR) / 2.5, 0, 1)
    save("flat_lullaby", y, 0.6)


def toys():
    x = t(0.3)  # A rubber ball that still squeaks after thirty years.
    f = 780 + 520 * np.clip(x / 0.07, 0, 1) - 380 * np.clip((x - 0.12) / 0.14, 0, 1)
    save("flat_ball", (sweep(x, f) + 0.5 * sweep(x, f * 2) + 0.24 * sweep(x, f * 3)) * (0.75 + 0.25 * np.sin(2 * np.pi * 92 * x))
         * np.sin(np.pi * np.clip(x / 0.29, 0, 1)) ** 0.8 + band(len(x), 2500, 8000) * env(x, 0.02, 0.05) * 0.12, 0.42)
    x = t(0.5)  # An enamel bowl on a tiled floor.
    y = sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.001, d) * a for f, d, a in ((893, 0.16, 1), (1457, 0.11, 0.6), (2411, 0.07, 0.4), (3380, 0.04, 0.2)))
    save("flat_bowl", y * (0.8 + 0.2 * np.sin(2 * np.pi * 17 * x)) + band(len(x), 300, 2400) * env(x, 0.001, 0.02) * 0.5, 0.42)


if __name__ == "__main__":
    tug()
    growing()
    lullaby()
    toys()
    print("Wrote the sounds of the radio flat")
