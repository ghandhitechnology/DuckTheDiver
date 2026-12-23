"""Makes the sounds for Empty Windows.

Run from the project folder:  python3 tools/make_city_audio.py
Needs numpy.

The radio's waltz and the dog's howl are written on the same bars. Wherever the melody on the radio
stops, the howl sings. Both files are exactly as long as each other, so they never drift apart.
"""
import numpy as np

from make_pipe_audio import SR, band, env, piano, place, save, space, sweep, t, wrap

BEAT = 0.62
BARS = 16
LONG = BEAT * 3 * BARS
A4 = 440.0

# (bar, beat, beats long, half steps above A). The radio keeps quiet in bars 4, 8, 12, 15 and 16.
RADIO = [(1, 0, 2, 7), (1, 2, 1, 3), (2, 0, 1, 2), (2, 1, 1, 3), (2, 2, 1, 5), (3, 0, 2, 3), (3, 2, 1, 0),
         (5, 0, 2, 5), (5, 2, 1, 8), (6, 0, 1, 7), (6, 1, 1, 5), (6, 2, 1, 3), (7, 0, 2, 2), (7, 2, 1, -5),
         (9, 0, 2, 7), (9, 2, 1, 3), (10, 0, 1, 2), (10, 1, 1, 3), (10, 2, 1, 5), (11, 0, 2, 3), (11, 2, 1, 7),
         (13, 0, 1, 5), (13, 1, 1, 3), (13, 2, 1, 2), (14, 0, 1, 0), (14, 1, 1, -1), (14, 2, 1, 2)]
# (bar, beat, beats long, from, to). Slides, because that is how a dog sings.
HOWL = [(4, 0, 3.2, -5, 0), (8, 0, 3.2, 2, -1), (12, 0, 3.2, 0, 3), (15, 0, 6.2, 7, 0)]
CHORDS = {"Am": (0, 3, 7), "E": (-5, -1, 2), "Dm": (5, 8, 12), "F": (-4, 0, 3)}
LINE = "Am E Am Am Dm Am E E Am E Am F Dm E Am Am".split()


def at(bar, beat):
    return ((bar - 1) * 3 + beat) * BEAT


def reed(half, seconds):
    """A small dance-band accordion: two reeds that disagree a little."""
    x = t(seconds + 0.12)
    f = A4 * 2 ** (half / 12)
    y = np.zeros(len(x))
    for det, a in ((1.0, 1), (1.0065, 0.8), (0.5, 0.35)):
        for k in range(1, 9):
            y += a * np.sin(2 * np.pi * f * det * k * x + k * det) / k ** 1.15
    swell = np.clip(x / 0.05, 0, 1) * np.clip((seconds + 0.12 - x) / 0.12, 0, 1) * (0.82 + 0.18 * np.sin(np.pi * np.clip(x / seconds, 0, 1)))
    return y * swell


def radio():
    y = np.zeros(int(SR * (LONG + 3)))
    for bar, beat, long, half in RADIO:
        place(y, reed(half, long * BEAT * 0.94) * 0.34, at(bar, beat))
    for i, name in enumerate(LINE):
        root, *rest = CHORDS[name]
        quiet = 0.55 if (i + 1) in (4, 8, 12, 15, 16) else 1.0  # The band waits for somebody to come in.
        place(y, piano(root - 24, 1.6, 1.2) * 0.9 * quiet, at(i + 1, 0))
        for beat in (1, 2):
            for half in (root, *rest):
                place(y, piano(half - 12, 0.7, 1.4) * 0.3 * quiet, at(i + 1, beat))
    y = wrap(y, LONG)
    n = len(y)
    f = np.fft.rfftfreq(n, 1 / SR)  # Through a speaker the size of a saucer.
    y = np.fft.irfft(np.fft.rfft(y) / (1 + (260 / np.maximum(f, 1)) ** 4) / (1 + (f / 3100) ** 6), n)
    y = np.tanh(y / np.abs(y).max() * 2.1)
    x = np.arange(n) / SR
    rng = np.random.default_rng(4)
    crackle = np.zeros(n)
    for i in rng.integers(0, n - 400, 260):
        crackle[i:i + 90] += rng.uniform(-1, 1) * np.exp(-np.arange(90) / rng.uniform(6, 26)) * rng.uniform(0.1, 0.5)
    hiss = band(n, 900, 5200, rng) * (0.05 + 0.02 * np.sin(2 * np.pi * x * round(LONG / 9) / LONG))
    save("radio_waltz", y * (0.93 + 0.07 * np.sin(2 * np.pi * x * round(LONG * 0.8) / LONG)) + crackle * 0.2 + hiss, 0.62, fade=False)


def howl():
    y = np.zeros(int(SR * (LONG + 6)))
    for bar, beat, long, a, b in HOWL:
        sec = long * BEAT
        x = t(sec)
        u = x / sec
        half = a + (b - a) * np.clip((u - 0.16) / 0.34, 0, 1) ** 0.8  # Up to the note, then hold it.
        half = half - 5 * np.exp(-u * 26) - 4.5 * np.clip((u - 0.86) / 0.14, 0, 1) ** 1.6
        wob = 0.22 * np.sin(2 * np.pi * 5.1 * x) * np.clip((u - 0.3) / 0.3, 0, 1)
        f = A4 * 2 ** ((half + wob) / 12)
        voice = sum(sweep(x, f * k) * amp for k, amp in ((1, 1), (2, 0.5), (3, 0.2), (4, 0.09), (5, 0.04)))
        voice += band(len(x), 500, 1700) * 0.05
        place(y, voice * np.sin(np.pi * np.clip(u, 0, 1)) ** 0.55 * (0.9 if a != 7 else 1.0), at(bar, beat))
    wet = space(y, 4.2, 1500, 21)
    save("howl", wrap(np.pad(y, (0, len(wet) - len(y))) * 0.32 + wet * 0.8, LONG), 0.6, fade=False)


def hits():
    x = t(0.5)  # A bottle cap against an umbrella.
    y = sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.0008, d) * a for f, d, a in ((2310, 0.09, 1), (3685, 0.06, 0.7), (5170, 0.04, 0.5), (1240, 0.03, 0.5)))
    save("tink", y + band(len(x), 2500, 9000) * env(x, 0.0005, 0.008) * 0.6, 0.6)
    x = t(0.26)
    save("squeak", (sweep(x, 1500 + 1500 * np.sin(np.pi * np.clip(x / 0.2, 0, 1)) + 160 * np.sin(2 * np.pi * 38 * x))
                    + 0.3 * sweep(x, 3100 + 2600 * np.sin(np.pi * np.clip(x / 0.2, 0, 1)))) * np.sin(np.pi * np.clip(x / 0.25, 0, 1)) ** 0.7, 0.5)
    x = t(0.6)  # Landing on a cap. It throws you back.
    f = 190 + 260 * np.clip(x / 0.16, 0, 1) + 40 * np.sin(2 * np.pi * 21 * x) * np.exp(-x * 7)
    save("boing", (sweep(x, f) + 0.4 * sweep(x, f * 2.76) + 0.2 * sweep(x, f * 5.4) * np.exp(-x * 14)) * env(x, 0.003, 0.16), 0.65)
    x = t(0.3)
    save("cloth", band(len(x), 120, 1500) * env(x, 0.02, 0.06) + band(len(x), 900, 5200) * env(np.maximum(0, x - 0.05), 0.02, 0.04) * 0.3, 0.5)
    x = t(1.5)  # Warm air letting go of a cellar.
    save("puff", band(len(x), 90, 900) * np.clip(x / 0.12, 0, 1) * np.exp(-x / 0.45) + band(len(x), 1400, 5200) * np.clip(x / 0.2, 0, 1) * np.exp(-x / 0.3) * 0.16, 0.55)


def street():
    """Wind between empty houses: it whistles a little in every broken window."""
    sec = 18
    n = int(SR * sec)
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    low = band(n, 60, 420) * (0.5 + 0.3 * np.sin(turn * 2) + 0.2 * np.sin(turn * 5 + 1))
    y = low + band(n, 500, 1500) * (0.5 + 0.5 * np.sin(turn * 3 + 2)) ** 3 * 0.3
    for f, k, ph in ((523, 2, 0), (698, 3, 2.1), (415, 1, 4)):
        f = round(f * sec) / sec
        y += np.sin(2 * np.pi * f * x + 2.2 * np.sin(turn * 7 + ph)) * (0.5 + 0.5 * np.sin(turn * k + ph)) ** 5 * 0.055
    save("street_wind", y, 0.5, fade=False)


if __name__ == "__main__":
    radio()
    howl()
    hits()
    street()
    print("Wrote the city sounds")
