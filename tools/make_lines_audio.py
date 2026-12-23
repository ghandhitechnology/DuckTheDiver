"""Makes the sounds for the washing lines and the pigeon gang.

Run from the project folder:  python3 tools/make_lines_audio.py
Needs numpy. line_twang is an A, so the game can play the radio's waltz on it.
"""
import numpy as np

from make_pipe_audio import SR, band, env, place, save, sweep, t


def lines():
    x = t(1.1)  # A perfect bounce. Bright, and in tune with the radio.
    body = sum(np.sin(2 * np.pi * 440 * k * x * (1 + 0.0006 * k * k)) * np.exp(-x * (3.2 + 2.1 * k)) / k ** 0.9 for k in range(1, 9))
    wob = 1 + 0.12 * np.sin(2 * np.pi * 13 * x) * np.exp(-x * 5)
    y = body * wob * np.clip(x / 0.002, 0, 1)
    y += sweep(x, 220 + 260 * np.exp(-x / 0.02)) * env(x, 0.002, 0.09) * 0.9  # The push itself.
    y += band(len(x), 1500, 7000) * env(x, 0.0008, 0.014) * 0.5
    save("line_twang", y, 0.62)

    x = t(0.62)  # Landing: the whole rope hums down low, and the hooks complain.
    f = 74 + 60 * np.exp(-x / 0.05) + 5 * np.sin(2 * np.pi * 9 * x)
    y = (sweep(x, f) + 0.5 * sweep(x, f * 2.02) + 0.24 * sweep(x, f * 3.05)) * env(x, 0.004, 0.13)
    y += band(len(x), 300, 1300) * env(x, 0.004, 0.035) * 0.5
    grit = np.sign(np.sin(2 * np.pi * np.cumsum(120 + 70 * np.sin(x * 14)) / SR)) * band(len(x), 500, 2100)
    y += grit * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 2 * 0.16
    save("line_thrum", y, 0.72)

    x = t(0.9)  # An old line gives up.
    y = band(len(x), 900, 9000) * env(x, 0.0006, 0.02) * 1.2
    for k, at in enumerate((0.0, 0.016, 0.05)):
        place(y, band(int(SR * 0.05), 1800, 8000) * env(t(0.05), 0.0005, 0.007), at)
    y += sweep(x, 520 * np.exp(-x / 0.1) + 60) * env(x, 0.001, 0.11) * 0.9
    lash = np.maximum(0, x - 0.17)
    y += band(len(x), 500, 3600) * np.clip(lash / 0.09, 0, 1) * np.exp(-lash / 0.09) * 0.5
    save("line_snap", y, 0.78)

    x = t(0.36)  # Wooden pegs.
    y = np.zeros(len(x))
    rng = np.random.default_rng(8)
    for at in np.cumsum(rng.uniform(0.012, 0.055, 7)):
        f = rng.uniform(1300, 2500)
        q = t(0.03)
        place(y, (np.sin(2 * np.pi * f * q) + 0.5 * np.sin(2 * np.pi * f * 2.42 * q)) * env(q, 0.0005, 0.005) * rng.uniform(0.35, 1), at)
    save("line_pegs", y, 0.5)

    x = t(5.2)  # A gust: it comes from far away, passes, and leaves the washing snapping.
    swell = np.clip(x / 1.3, 0, 1) ** 2 * np.clip((5.1 - x) / 2.4, 0, 1) ** 1.4
    y = band(len(x), 110, 640) * swell
    y += band(len(x), 700, 2300) * swell ** 2 * 0.34
    y += sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.05 * np.sin(2 * np.pi * r * x)) * (0.9 + 0.12 * swell)) / SR) * swell ** 3 * 0.035 for f, r in ((612, 0.7), (871, 0.45)))
    rng = np.random.default_rng(9)
    for at in np.cumsum(rng.uniform(0.07, 0.15, 30)) + 0.7:  # Cloth.
        if at < 4.4:
            q = t(0.09)
            place(y, band(len(q), 250, 3200, rng) * env(q, 0.004, 0.018) * rng.uniform(0.1, 0.42) * np.interp(at, x, swell), at)
    save("line_gust", y, 0.6)


def throat(x, f, breath=0.1):
    """A pigeon hums with its beak shut."""
    y = sweep(x, f) + 0.34 * sweep(x, f * 2) + 0.12 * sweep(x, f * 3)
    return y * (0.72 + 0.28 * np.sin(2 * np.pi * 27 * x)) + band(len(x), 200, 900) * breath


def pigeons():
    y = np.zeros(int(SR * 1.25))  # Croo, croo-oo.
    for at, sec, a, b in ((0.0, 0.26, 270, 330), (0.34, 0.2, 330, 380), (0.56, 0.5, 390, 262)):
        x = t(sec)
        u = x / sec
        place(y, throat(x, a + (b - a) * u) * np.sin(np.pi * u) ** 0.6, at)
    save("pigeon_coo", y, 0.5)

    y = np.zeros(int(SR * 0.42))  # The sharp one, before it comes.
    for at, sec, a, b in ((0.0, 0.1, 420, 640), (0.12, 0.26, 660, 830)):
        x = t(sec)
        u = x / sec
        place(y, (throat(x, a + (b - a) * u ** 0.6, 0.16) + 0.3 * np.sign(np.sin(2 * np.pi * np.cumsum(a + (b - a) * u) / SR))) * np.sin(np.pi * u) ** 0.4, at)
    save("pigeon_call", y, 0.6)

    y = np.zeros(int(SR * 0.62))  # Three wings, so the clapping limps.
    rng = np.random.default_rng(12)
    for k in range(4):
        for off, loud in ((0.0, 1.0), (0.022, 0.8), (0.066, 0.55)):
            q = t(0.07)
            place(y, band(len(q), 260, 2600, rng) * env(q, 0.002, 0.012) * loud * (1 - k * 0.17), k * 0.135 + off)
    save("pigeon_wings", y, 0.6)

    x = t(0.24)  # A peck, and a seed is gone.
    y = np.sin(2 * np.pi * 1500 * x) * env(x, 0.0006, 0.007) + band(len(x), 900, 5200) * env(x, 0.0006, 0.009)
    place(y, sweep(t(0.13), 900 + 900 * t(0.13) / 0.13) * env(t(0.13), 0.01, 0.04) * 0.7, 0.05)
    save("pigeon_steal", y, 0.6)


if __name__ == "__main__":
    lines()
    pigeons()
    print("Wrote the sounds of the washing lines")
