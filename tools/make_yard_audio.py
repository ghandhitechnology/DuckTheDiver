"""Makes the sounds for the playground and the school.

Run from the project folder:  python3 tools/make_yard_audio.py
Needs numpy.
"""
import numpy as np

from make_pipe_audio import SR, band, env, save, sweep, t

RNG = np.random.default_rng(31)


def rubbed(x, freq, rough, seed):
    """Dry metal turning on dry metal: it sticks, lets go and sticks again."""
    rng = np.random.default_rng(seed)
    wob = np.convolve(rng.standard_normal(len(x)), np.ones(900) / 900, "same")
    f = freq * (1 + wob * rough)
    y = sum(sweep(x, f * k) * a for k, a in ((1, 1), (2.02, 0.6), (3.05, 0.42), (4.4, 0.2), (6.1, 0.12)))
    return y * (0.6 + 0.4 * np.sign(np.sin(np.cumsum(f) * 2 * np.pi / SR / 9)))


def yard():
    x = t(0.62)  # The roundabout, once for every eighth of a turn.
    f = 410 + 150 * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 2 - 60 * x
    y = rubbed(x, f, 2.2, 1) * np.sin(np.pi * np.clip(x / 0.55, 0, 1)) ** 1.4
    save("yard_creak", y * 0.7 + band(len(x), 300, 1400, RNG) * env(x, 0.02, 0.16) * 0.25, 0.5)

    x = t(0.5)  # A chain that carries weight, at the end of every swing.
    f = 780 - 190 * np.clip(x / 0.3, 0, 1)
    y = rubbed(x, f, 1.5, 2) * np.sin(np.pi * np.clip(x / 0.36, 0, 1)) ** 1.2 * 0.6
    for i, at in enumerate((0.02, 0.07, 0.13, 0.21, 0.26)):
        n = int(at * SR)
        k = x[:len(x) - n]
        y[n:] += sum(np.sin(2 * np.pi * g * k + g) * env(k, 0.0006, 0.02) for g in (3100 + 210 * i, 4700 - 170 * i)) * 0.16
    save("yard_chain", y, 0.45)

    x = t(0.9)  # A belly on polished metal.
    y = band(len(x), 700, 4200, RNG) * np.clip(x / 0.12, 0, 1) * np.clip((0.9 - x) / 0.5, 0, 1)
    y += rubbed(x, 240 + 160 * x, 0.6, 3) * np.sin(np.pi * np.clip(x / 0.9, 0, 1)) * 0.12
    save("yard_slide", y, 0.42)

    x = t(0.5)  # One end of the seesaw meets the ground.
    y = sweep(x, 150 * np.exp(-x * 5) + 62) * env(x, 0.002, 0.09) + band(len(x), 200, 1300, RNG) * env(x, 0.001, 0.03) * 0.8
    y += sum(np.sin(2 * np.pi * g * x) * env(x, 0.001, d) * a for g, d, a in ((417, 0.12, 0.25), (1130, 0.06, 0.12)))
    save("yard_thunk", y, 0.72)

    x = t(0.24)  # An old rubber ball.
    y = sweep(x, 330 * np.exp(-x * 9) + 120) * env(x, 0.002, 0.05) + band(len(x), 500, 2600, RNG) * env(x, 0.0008, 0.012) * 0.5
    save("yard_bounce", y, 0.6)

    x = t(0.34)  # Sand, thrown or stepped in.
    y = band(len(x), 1500, 8000, RNG) * env(x, 0.012, 0.07) * (0.7 + 0.3 * np.random.default_rng(6).random(len(x)))
    save("yard_sand", y, 0.4)

    sec = 6  # The air over the roundabout, once it starts to turn. It comes round twice a second.
    n = SR * sec
    x = np.arange(n) / SR
    turn = 2 * np.pi * x
    y = band(n, 140, 900, RNG) * (0.62 + 0.38 * np.sin(turn * 2)) + band(n, 900, 3600, RNG) * (0.5 + 0.5 * np.sin(turn * 2 + 1.1)) ** 2 * 0.28
    y += band(n, 2600, 9000, RNG) * (0.5 + 0.5 * np.sin(turn * 3)) ** 6 * 0.14  # Leaves.
    save("yard_whirl", y, 0.6, fade=False)


def school():
    x = t(3.2)  # A brass hand bell, moved by nothing but the draught.
    y = np.zeros(len(x))
    for f, d, a in ((1046, 1.1, 1), (2089, 0.7, 0.55), (2520, 0.5, 0.38), (3140, 0.42, 0.3), (4190, 0.24, 0.18), (523, 1.5, 0.3)):
        y += np.sin(2 * np.pi * f * x) * np.exp(-x / d) * a * (1 + 0.16 * np.sin(2 * np.pi * (2.1 + f * 0.0004) * x))
    save("school_bell", y * np.clip(x / 0.004, 0, 1) + band(len(x), 2500, 7000, RNG) * env(x, 0.0006, 0.006) * 0.4, 0.5)

    x = t(0.4)  # One sheet of paper that takes off.
    rng = np.random.default_rng(12)
    crackle = np.zeros(len(x))
    for i in rng.integers(0, len(x) - 900, 46):
        crackle[i:i + 300] += rng.uniform(-1, 1) * np.exp(-np.arange(300) / rng.uniform(8, 60)) * np.exp(-i / SR / 0.16)
    save("school_paper", band(len(x), 900, 6000, RNG) * env(x, 0.03, 0.08) * 0.5 + crackle * 0.5, 0.4)

    x = t(0.34)  # Two pieces of furniture, met on the water.
    y = sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.0015, d) * a for f, d, a in ((196, 0.07, 1), (431, 0.045, 0.6), (873, 0.02, 0.35)))
    save("school_knock", y + band(len(x), 300, 1800, RNG) * env(x, 0.001, 0.012) * 0.4, 0.6)

    x = t(1.1)  # Still water against a step.
    y = band(len(x), 250, 1300, RNG) * np.sin(np.pi * np.clip(x / 1.05, 0, 1)) ** 2
    y += sweep(x, 420 + 260 * np.sin(2 * np.pi * 2.3 * x) ** 2) * np.sin(np.pi * np.clip(x / 0.8, 0, 1)) ** 4 * 0.16
    save("school_lap", y, 0.4)

    sec = 16  # The wind stays outside. You hear it lean on the windows.
    n = SR * sec
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    y = band(n, 50, 260, RNG) * (0.55 + 0.3 * np.sin(turn * 2 + 0.6) + 0.15 * np.sin(turn * 5))
    for f, k, ph in ((311, 1, 0.4), (392, 2, 2.6), (466, 3, 4.4)):
        f = round(f * sec) / sec
        y += np.sin(2 * np.pi * f * x + 1.6 * np.sin(turn * 5 + ph)) * (0.5 + 0.5 * np.sin(turn * k + ph)) ** 6 * 0.05
    save("school_wind", y, 0.42, fade=False)


if __name__ == "__main__":
    yard()
    school()
    print("Wrote the yard and school sounds")
