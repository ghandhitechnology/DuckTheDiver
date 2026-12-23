"""Makes the sounds of the siren outdoors, the counter and the pump house.

Run from the project folder:  python3 tools/make_siren_audio.py
Needs numpy. Names in brackets run only a part:  python3 tools/make_siren_audio.py sirens
"""
import sys

import numpy as np

from make_pipe_audio import SR, band, env, place, save, space, sweep, t, wrap

R = np.random.default_rng(31)


def tone(x, low, high):
    """Fades everything outside a range of pitches out of a finished sound."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4), len(x))


def cranked(points, seconds, turn, seed):
    """A siren that somebody winds by hand. A drum with holes chops the air, and every turn of the crank gives it a
    little push. `points` are (second, pitch). It never quite holds its note."""
    x = t(seconds)
    rng = np.random.default_rng(seed)
    f = np.interp(x, [p[0] for p in points], [p[1] for p in points])
    k = int(SR * 0.35)  # The drum is heavy: no corner in the curve.
    f = np.convolve(np.pad(f, (k, k), mode="edge"), np.hanning(2 * k + 1) / np.hanning(2 * k + 1).sum(), "valid")[:len(x)]
    top = f / max(p[1] for p in points)
    push = np.sin(2 * np.pi * np.cumsum(turn * (0.4 + 0.6 * top)) / SR)
    f = f * (1 + 0.011 * push + 0.004 * band(len(x), 0.5, 5, rng))
    y = np.zeros(len(x))
    for ratio, loud in ((1.0, 1.0), (1.2, 0.62), (0.5, 0.35), (1.008, 0.5)):  # Two rows of holes, a third apart, and a drum that is no longer round.
        ph = 2 * np.pi * np.cumsum(f * ratio) / SR
        for h, a in ((1, 1.0), (2, 0.42), (3, 0.5), (4, 0.16), (5, 0.24), (7, 0.12), (9, 0.06)):
            y += loud * a * np.sin(ph * h + h * ratio)
    air = tone(rng.standard_normal(len(x)), 300, 2400) * 0.25
    return (y + air) * np.clip(top, 0, 1) ** 1.7 * (0.86 + 0.14 * push)


def hills(y, late, dull, seed):
    """Comes back from the hills, twice, and rolls away."""
    n = len(y) + int(SR * 3.2)
    out = np.zeros(n)
    place(out, y, 0)
    place(out, tone(y, 60, dull * 0.8) * 0.5, late)
    place(out, tone(y, 60, dull * 0.6) * 0.3, late * 2.3)
    wet = space(out, 5.0, dull, seed)
    return np.pad(out / np.abs(out).max(), (0, len(wet) - n)), wet


def sirens():
    far = cranked([(0, 40), (0.5, 70), (4.6, 392), (9.5, 388), (17, 96), (18, 60)], 18, 1.5, 3)
    dry, wet = hills(tone(far, 90, 1500), 0.62, 900, 5)
    save("siren_far", (dry * 0.5 + wet * 0.9)[:int(SR * 20)], 0.72)
    # The nearer one stops a half step above the other, and there they grind against each other.
    near = cranked([(0, 30), (0.4, 60), (3.8, 415), (8.4, 411), (14.5, 80), (15.4, 40)], 15.4, 1.9, 8)
    dry, wet = hills(tone(near, 110, 3400), 0.38, 1600, 9)
    growl = tone(np.tanh(near / np.abs(near).max() * 3.0), 80, 900)
    save("siren_near", (dry * 0.85 + wet * 0.6 + np.pad(growl, (0, len(dry) - len(growl))) * 0.35)[:int(SR * 17.4)], 0.8)
    both = np.zeros(int(SR * 20))
    place(both, tone(far, 60, 420) * 0.7, 0)
    place(both, tone(near, 60, 420), 2.6)
    wall = space(both, 2.4, 420, 6)[:len(both)]
    save("siren_wall", tone(wall, 50, 520), 0.55)


def rain():
    sec = 9
    n = int(SR * sec)
    beat = 2 * np.pi * np.arange(n) / SR / sec
    y = np.zeros(int(SR * (sec + 0.5)))
    for _ in range(1500):  # Every drop is heavy enough to be heard by itself.
        big = R.random() ** 3
        x = t(0.03 + 0.05 * big)
        f = R.uniform(170, 520) * (1.3 - 0.6 * big)
        d = band(len(x), 220, 2600 - 1500 * big, R) * env(x, 0.0008, 0.005 + 0.012 * big) + sweep(x, f * (1 - 2.4 * x)) * env(x, 0.001, 0.014 + 0.02 * big) * 0.8
        place(y, d * (0.1 + 0.9 * big), R.uniform(0, sec))
    bed = band(n, 130, 1500, R) * (0.8 + 0.2 * np.sin(beat * 2)) + band(n, 1600, 6000, R) * 0.16 * (0.7 + 0.3 * np.sin(beat * 3 + 1))
    low = band(n, 32, 110, R) * (0.6 + 0.4 * np.sin(beat + 2))
    fizz = band(n, 4200, 11000, R) * np.clip(np.sin(beat * 5) * np.sin(beat * 7 + 1), 0, 1) ** 2 * 0.25
    save("siren_rain", wrap(y, sec) * 0.62 + bed * 0.5 + low * 0.5 + fizz, 0.62, fade=False)
    # The same through a roof: dull boards, and here and there a sheet of tin.
    y = np.zeros(int(SR * (sec + 0.6)))
    for _ in range(620):
        x = t(0.2)
        big = R.random() ** 2
        if R.random() < 0.13:
            d = sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.0008, R.uniform(0.02, 0.05)) for f in R.uniform(700, 2100, 3)) * 0.12
        else:
            d = sweep(x, R.uniform(95, 210) * (1 - 0.7 * x)) * env(x, 0.0015, 0.022) + band(len(x), 90, 700, R) * env(x, 0.001, 0.012) * 0.7
        place(y, d * (0.15 + 0.85 * big), R.uniform(0, sec))
    save("siren_roof", wrap(y, sec) + band(n, 70, 460, R) * (0.75 + 0.25 * np.sin(beat * 2 + 1)) * 0.42, 0.6, fade=False)
    # On the umbrella, right over your ears. Tight cloth, warm and close.
    sec = 7
    n = int(SR * sec)
    y = np.zeros(int(SR * (sec + 0.5)))
    at = 0.0
    while at < sec:
        x = t(0.16)
        hard = R.random() ** 1.6
        f = R.choice([164, 185, 208, 233, 262, 311]) * R.uniform(0.98, 1.03)
        d = sweep(x, f * (1 + 0.5 * np.exp(-x * 130))) * env(x, 0.0008, 0.026 + 0.012 * hard)
        d += 0.4 * sweep(x, f * 2.31) * env(x, 0.0006, 0.012) + band(len(x), 500, 3800, R) * env(x, 0.0004, 0.0035) * 0.6
        d += band(len(x), 2600, 9000, R) * env(x, 0.0002, 0.0045 + 0.004 * hard) * 1.15  # The tick on the cloth. The music leaves room for it up here.
        place(y, d * (0.22 + 0.78 * hard), at)
        at += R.exponential(1 / 27.0)
    run = band(n, 700, 2600, R) * (0.6 + 0.4 * np.sin(2 * np.pi * np.arange(n) / SR / sec * 3)) * 0.05  # And the curtain running off all round.
    save("siren_drum", wrap(y, sec) * 0.8 + run + band(n, 120, 420, R) * 0.06, 0.66, fade=False)
    sec = 8
    n = int(SR * sec)
    beat = 2 * np.pi * np.arange(n) / SR / sec
    y = np.zeros(int(SR * (sec + 0.5)))
    for _ in range(46):  # Something in the ground lets go of its breath.
        x = t(R.uniform(0.09, 0.2))
        f = R.uniform(70, 150)
        place(y, sweep(x, f + 260 * x) * np.clip(np.sin(np.pi * x / x[-1]), 0, 1) ** 0.7 * R.uniform(0.2, 0.8), R.uniform(0, sec))
    hum = sum(np.sin(2 * np.pi * round(f * sec) / sec * np.arange(n) / SR + 0.8 * np.sin(beat * k)) * a for f, k, a in ((61.7, 1, 0.5), (92.5, 2, 0.3), (131, 1, 0.22), (185, 3, 0.12), (262, 2, 0.07)))
    save("siren_smog", wrap(y, sec) * 0.5 + hum * (0.75 + 0.25 * np.sin(beat * 2)) + band(n, 200, 900, R) * 0.32 * (0.6 + 0.4 * np.sin(beat * 3 + 1)), 0.6, fade=False)


def small():
    x = t(2.6)  # A whole reed bed of birds, up at once and away.
    y = np.zeros(int(SR * 3.2))
    for _ in range(24):
        gap = R.uniform(0.05, 0.075)
        at = R.uniform(0, 0.55)
        for k in range(R.integers(12, 26)):
            z = t(0.05)
            place(y, band(len(z), 220, 1900, R) * env(z, 0.006, 0.012) * R.uniform(0.5, 1) * np.exp(-k * 0.13), at + k * gap)
    for _ in range(16):
        z = t(0.09)
        f = R.uniform(2300, 3700)
        place(y, sweep(z, f * (1 + 0.25 * np.sin(np.pi * z / 0.09))) * np.sin(np.pi * z / z[-1]) * R.uniform(0.03, 0.12), R.uniform(0.05, 1.7))
    save("siren_birds", y, 0.7)
    x = t(0.4)  # A drop that burns.
    save("siren_hiss", band(len(x), 2200, 9000, R) * env(x, 0.004, 0.07) * (0.6 + 0.4 * band(len(x), 20, 90, R)) + sweep(x, 700 - 900 * x) * env(x, 0.002, 0.012) * 0.3, 0.5)

    def frog(name, f, seconds, rate, seed):
        x = t(seconds)
        r = np.random.default_rng(seed)
        saw = 2 * ((np.cumsum(np.full(len(x), rate)) / SR) % 1) - 1
        pulse = np.exp(-(saw + 1) * 3.2)
        throat = sweep(x, f * (1 + 0.12 * np.sin(np.pi * x / seconds))) + 0.5 * sweep(x, f * 2.02) + 0.22 * sweep(x, f * 3.1)
        save(name, throat * pulse * np.clip(np.sin(np.pi * np.clip(x / seconds, 0, 1)), 0, 1) ** 0.6 + band(len(x), f, f * 3, r) * pulse * 0.12, 0.5)
    frog("siren_frog", 640, 0.34, 46, 2)
    frog("siren_frog_low", 212, 0.62, 31, 3)
    y = np.zeros(int(SR * 0.7))
    for k in range(9):
        x = t(0.034)
        place(y, (sweep(x, 4180) + 0.3 * sweep(x, 4310)) * np.sin(np.pi * x / x[-1]) * (0.5 + 0.06 * k), k * 0.058)
    save("siren_cricket", y, 0.32)


def click(seed):
    r = np.random.default_rng(seed)
    x = t(0.02)
    f = r.uniform(1900, 2700)
    y = np.exp(-x / 0.0006) * np.sign(np.sin(2 * np.pi * 900 * x + 0.4)) + np.sin(2 * np.pi * f * x) * np.exp(-x / 0.0021) * 0.7 + np.sin(2 * np.pi * f * 2.6 * x) * np.exp(-x / 0.0012) * 0.3
    return y * np.clip(x / 0.00006, 0, 1)


def counter():
    for i in range(3):
        save("siren_click_%d" % i, click(50 + i), 0.75)
    sec = 5
    y = np.zeros(int(SR * (sec + 0.1)))
    at = 0.0
    while at < sec:  # So many that they run into each other.
        place(y, click(R.integers(0, 40)) * R.uniform(0.35, 1.0), at)
        at += R.exponential(1 / 88.0)
    save("siren_crackle", np.tanh(wrap(y, sec) * 0.9), 0.62, fade=False)


def pumps():
    x = t(1.5)  # The one that still turns: a heart as big as a cupboard, felt more than heard.
    beat = (sweep(x, 62 * np.exp(-x * 7) + 34) * env(x, 0.012, 0.15) + band(len(x), 60, 260, R) * env(x, 0.01, 0.07) * 0.5
            + sweep(x, 190 * np.exp(-x * 9) + 96) * env(x, 0.006, 0.08) * 0.75)
    second = np.zeros(len(x))
    place(second, beat[:int(SR * 1.1)] * 0.62, 0.34)
    save("pump_beat", beat + second + band(len(x), 300, 1300, R) * env(np.maximum(0, x - 0.3), 0.08, 0.13) * 0.09, 0.8)
    sec = 6
    n = int(SR * sec)
    z = 2 * np.pi * np.arange(n) / SR / sec
    hum = sum(np.sin(2 * np.pi * round(f * sec) / sec * np.arange(n) / SR + 0.5 * np.sin(z * k)) * a for f, k, a in ((49, 1, 0.6), (98, 2, 0.4), (147, 1, 0.2), (196.5, 3, 0.13), (294, 2, 0.08)))
    save("pump_hum", hum * (0.85 + 0.15 * np.sin(z * 8)) + band(n, 120, 800, R) * 0.12, 0.5, fade=False)
    x = t(1.7)  # Steam finds a way out.
    save("pump_steam", (band(len(x), 900, 7500, R) * 0.8 + band(len(x), 200, 900, R) * 0.5) * np.clip(x / 0.05, 0, 1) * np.exp(-x / 0.5) + sweep(x, 2150 + 120 * np.sin(x * 40)) * env(x, 0.05, 0.3) * 0.08, 0.6)
    x = t(1.3)  # A wheel that nobody has turned for thirty years.
    grit = np.sign(np.sin(2 * np.pi * np.cumsum(34 + 40 * np.sin(np.pi * x / 1.3) + 9 * band(len(x), 2, 14, R)) / SR))
    save("pump_valve", (grit * band(len(x), 260, 1500, R) * 0.8 + sweep(x, 520 + 130 * np.sin(x * 9)) * 0.22 + sweep(x, 1240 + 210 * np.sin(x * 9 + 0.4)) * 0.09) * np.clip(np.sin(np.pi * np.clip(x / 1.29, 0, 1)), 0, 1) ** 0.8, 0.62)
    x = t(0.7)  # A piston at the end of its way.
    save("pump_clunk", sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.001, d) * a for f, d, a in ((88, 0.1, 1), (213, 0.07, 0.6), (467, 0.09, 0.3), (1130, 0.05, 0.12))) + band(len(x), 100, 1400, R) * env(x, 0.001, 0.02) * 0.6, 0.62)
    x = t(5.0)  # Far away, a lot of water decides to leave.
    y = band(len(x), 60, 520, R) * np.clip(np.sin(np.pi * np.clip(x / 5, 0, 1)), 0, 1) ** 0.7
    for _ in range(40):
        z = t(R.uniform(0.08, 0.22))
        place(y, sweep(z, R.uniform(90, 200) + 300 * z) * np.sin(np.pi * z / z[-1]) * R.uniform(0.1, 0.5), R.uniform(0.5, 4.4))
    save("pump_drain", y + sweep(x, 70 - 6 * x) * np.sin(np.pi * np.clip(x / 5, 0, 1)) * 0.5, 0.7)


if __name__ == "__main__":
    parts = {"sirens": sirens, "rain": rain, "small": small, "counter": counter, "pumps": pumps}
    for name in sys.argv[1:] or parts:
        parts[name]()
    print("Wrote the sounds of the siren")
