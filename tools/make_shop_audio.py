"""Makes the sounds for the supermarket and the curtain bat.

Run from the project folder:  python3 tools/make_shop_audio.py
Needs numpy. The room adds its own echo, so these are mostly dry.
"""
import numpy as np

from make_pipe_audio import SR, band, env, place, save, sweep, t


def ring(x, pitches, decays, loud):
    """Thin metal that has been hit."""
    return sum(np.sin(2 * np.pi * f * x + f) * env(x, 0.0006, d) * a for f, d, a in zip(pitches, decays, loud))


def late(x, by):
    return np.maximum(0, x - by)


def bat():
    rng = np.random.default_rng(11)
    x = t(0.62)  # A shiver runs down the cloth, and its claws rattle on the rail like curtain rings.
    y = band(len(x), 700, 4200, rng) * np.clip(x / 0.08, 0, 1) * np.exp(-late(x, 0.4) / 0.05) * (0.55 + 0.45 * np.sin(2 * np.pi * 27 * x)) * 0.4
    for k in range(9):
        q = late(x, 0.03 + k * 0.045 + rng.uniform(0, 0.012)) * (x > 0.03 + k * 0.045)
        y += ring(q, (2900 + 170 * k, 4700 + 90 * k), (0.014, 0.01), (0.5, 0.35)) * (q > 0)
    save("bat_shiver", y, 0.5)
    x = t(0.2)  # Two claws, shifting their hold.
    y = band(len(x), 1800, 7000, rng) * (env(x, 0.0005, 0.006) + 0.8 * env(late(x, 0.075), 0.0005, 0.007) * (x > 0.075))
    save("bat_click", y + ring(x, (3300,), (0.02,), (0.3,)), 0.55)
    x = t(0.7)  # A whole curtain comes down on you.
    y = sweep(x, 150 * np.exp(-x * 7) + 46) * env(x, 0.004, 0.13) * 1.1 + band(len(x), 90, 900, rng) * env(x, 0.01, 0.12)
    y += band(len(x), 400, 2600, rng) * env(late(x, 0.05), 0.04, 0.16) * 0.35
    save("bat_wrap", np.tanh(y * 1.4), 0.75)
    x = t(0.62)  # It is sorry for itself. Nasal, like any small dog with a flat nose.
    u = x / 0.62
    f = 760 - 230 * u + 120 * np.sin(np.pi * np.clip(u * 1.6, 0, 1)) + 26 * np.sin(2 * np.pi * 9 * x)
    y = sum(sweep(x, f * k) * a for k, a in ((1, 0.5), (2, 1.0), (3, 0.55), (4, 0.3), (5, 0.12))) * np.sin(np.pi * np.clip(u, 0, 1)) ** 0.7
    save("bat_whine", y + band(len(x), 1500, 4500, rng) * np.sin(np.pi * u) * 0.12, 0.45)
    x = t(0.55)  # Heaving its wings over the floor.
    y = band(len(x), 160, 1300, rng) * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 1.6 * (0.8 + 0.2 * np.sin(2 * np.pi * 31 * x))
    save("bat_drag", y, 0.45)
    x = t(1.9)  # Breathing. The one thing a curtain does not do.
    y = band(len(x), 300, 1500, rng) * (np.exp(-((x - 0.45) / 0.22) ** 2) * 0.7 + np.exp(-((x - 1.25) / 0.32) ** 2))
    y += sweep(x, 175 + 14 * np.sin(2 * np.pi * 21 * x)) * np.exp(-((x - 1.28) / 0.2) ** 2) * 0.12  # A hint of a snore.
    save("bat_breath", y, 0.4)
    x = t(0.5)  # Landing on its back.
    y = sweep(x, 120 * np.exp(-x * 9) + 52) * env(x, 0.003, 0.08) + band(len(x), 200, 1700, rng) * env(x, 0.006, 0.09) * 0.7
    y += band(len(x), 300, 1500, rng) * env(late(x, 0.14), 0.02, 0.07) * (x > 0.14) * 0.4
    save("bat_flop", y, 0.65)
    x = t(0.5)  # A wing swept across the floor.
    y = band(len(x), 140, 1900, rng) * np.sin(np.pi * np.clip(x / 0.42, 0, 1)) ** 2.2 + band(len(x), 60, 260, rng) * np.sin(np.pi * np.clip(x / 0.42, 0, 1)) * 0.6
    save("bat_sweep", y, 0.6)


def shop():
    rng = np.random.default_rng(23)
    x = t(0.4)  # An empty can lands on a tiled floor.
    y = ring(x, (1180, 1930, 2870, 4210), (0.055, 0.045, 0.035, 0.02), (0.8, 1, 0.6, 0.35)) + band(len(x), 1200, 6000, rng) * env(x, 0.0005, 0.006) * 0.8
    for by, a in ((0.09, 0.4), (0.15, 0.22), (0.19, 0.12)):
        y += ring(late(x, by), (1210, 1990, 2900), (0.03, 0.026, 0.02), (0.8, 1, 0.5)) * (x > by) * a
    save("can_hit", y, 0.55)
    x = t(0.9)  # And rolls. The seam ticks every time round.
    turn = 9.5 - 5 * x
    y = band(len(x), 500, 2600, rng) * 0.35 * np.exp(-x / 0.45)
    y = (y + ring(x % 0.06, (1500, 2300), (0.012, 0.01), (0.25, 0.3)) * np.exp(-x / 0.4)) * (0.7 + 0.3 * np.sin(2 * np.pi * np.cumsum(turn) / SR)) * np.clip(x / 0.03, 0, 1)
    save("can_roll", y, 0.45)
    x = t(1.1)  # A whole tower of them.
    y = np.zeros(int(SR * 1.6))
    for k in range(17):
        f = rng.uniform(0.82, 1.25)
        q = t(0.2)
        place(y, (ring(q, (1180 * f, 1930 * f, 2870 * f), (0.045, 0.036, 0.026), (0.8, 1, 0.5)) + band(len(q), 1200, 6000, rng) * env(q, 0.0005, 0.005) * 0.6) * rng.uniform(0.3, 1.0) * (1 - k / 24), 0.85 * (k / 17) ** 1.25)
    save("can_fall", y, 0.7)
    x = t(0.85)  # A wheel that needed oil thirty years ago.
    f = 1240 + 210 * np.sin(2 * np.pi * 3.4 * x) + 60 * np.sin(2 * np.pi * 47 * x)
    y = (sweep(x, f) + 0.5 * sweep(x, f * 2.02)) * np.clip(np.sin(2 * np.pi * 3.4 * x + 0.6), 0, 1) ** 0.7 * np.exp(-x / 0.5)
    y += band(len(x), 120, 700, rng) * np.exp(-x / 0.4) * 0.7 + ring(x % 0.11, (840, 1310), (0.015, 0.012), (0.2, 0.2)) * np.exp(-x / 0.4)
    save("trolley_roll", y * np.clip(x / 0.02, 0, 1), 0.5)
    x = t(1.3)  # The belt at the till gets a little power, and jerks.
    y = sweep(x, 92 + 40 * np.clip(x / 0.2, 0, 1) - 60 * np.clip((x - 1.0) / 0.3, 0, 1)) * 0.5 + band(len(x), 200, 900, rng) * 0.35
    y = np.tanh(y * 1.8) * (0.75 + 0.25 * np.sin(2 * np.pi * 14 * x)) * np.clip(x / 0.06, 0, 1) * np.clip((1.3 - x) / 0.25, 0, 1)
    save("shop_belt", y + ring(x, (700, 1130), (0.03, 0.02), (0.6, 0.5)), 0.42)
    x = t(0.9)  # A gate for trolleys. It only swings one way.
    y = ring(x, (412, 731, 1163, 1840), (0.16, 0.12, 0.08, 0.05), (0.9, 0.8, 0.6, 0.4)) + band(len(x), 400, 3000, rng) * env(x, 0.0008, 0.012)
    for k in range(5):
        by = 0.12 + k * 0.085
        y += ring(late(x, by), (520, 940), (0.05, 0.04), (0.4, 0.4)) * (x > by) * 0.55 ** k
    save("shop_gate", y, 0.65)
    x = t(0.9)  # Grain, running out of a sack.
    y = band(len(x), 1800, 8000, rng) * (np.abs(rng.standard_normal(len(x))) > 1.1) * np.clip(x / 0.03, 0, 1) * np.exp(-x / 0.35)
    save("shop_pour", y + band(len(x), 500, 2200, rng) * np.exp(-x / 0.25) * 0.25, 0.5)
    x = t(0.4)  # A sheet of paper turns over in the air.
    y = band(len(x), 1200, 6500, rng) * (np.sin(2 * np.pi * 11 * x) ** 2) * np.sin(np.pi * np.clip(x / 0.38, 0, 1))
    save("shop_paper", y, 0.35)


def loops():
    """These repeat without a seam: every wave in them fits a whole number of times."""
    sec = 14
    n = int(SR * sec)
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    rng = np.random.default_rng(31)
    y = band(n, 45, 260, rng) * (0.55 + 0.25 * np.sin(turn * 2) + 0.2 * np.sin(turn * 3 + 1))  # The street, through a wall.
    y += band(n, 260, 900, rng) * (0.5 + 0.5 * np.sin(turn * 2 + 2)) ** 3 * 0.12
    for f, a in ((50, 0.16), (100, 0.12), (150, 0.04), (201, 0.03)):  # Somewhere a freezer is still running.
        y += np.sin(2 * np.pi * round(f * sec) / sec * x) * a * (0.8 + 0.2 * np.sin(turn * 5))
    save("shop_air", y, 0.5, fade=False)
    sec = 8
    n = int(SR * sec)
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    y = band(n, 900, 3800, rng) * 0.03
    for f, a in ((50, 0.5), (100, 1), (200, 0.45), (300, 0.3), (400, 0.12), (650, 0.05)):
        y += np.sin(2 * np.pi * round(f * sec) / sec * x + f) * a * (0.85 + 0.15 * np.sin(turn * 3 + f))
    save("shop_hum", y, 0.45, fade=False)
    sec = 12
    n = int(SR * sec)
    x = np.arange(n) / SR
    turn = 2 * np.pi * x / sec
    wave = (0.5 + 0.5 * np.sin(turn * 3)) ** 2
    slow = (0.5 + 0.5 * np.sin(turn * 2 + 2)) ** 2
    y = band(n, 60, 480, rng) * (0.35 + 0.65 * wave) + band(n, 300, 1500, rng) * (0.12 + 0.4 * slow) * 0.6
    y += np.sin(2 * np.pi * round(41 * sec) / sec * x) * 0.2 * (0.6 + 0.4 * np.sin(turn))
    save("shop_wash", y, 0.55, fade=False)


if __name__ == "__main__":
    bat()
    shop()
    loops()
    print("Wrote the shop's sounds")
